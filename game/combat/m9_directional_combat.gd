class_name M9DirectionalCombat
extends RefCounted
## Deep Directional Combat Resolver (`combat.style = "directional"`, Owner Decision 6, native in `game/`).
## Reads canonical `data/combat/{input_modes,movesets,weapons,stances,vitals,hit_zones}.json` via `DataRoot`.
## Features:
##   - 4-way directional swing & guard matching (`LEFT`, `RIGHT`, `OVERHEAD`, `THRUST`)
##   - Chamber / parry windows (matching guard in parry window -> 0 dmg, staggers attacker, riposte window)
##   - Clean directional block vs guard-break when stamina exhausted
##   - Mid-windup feint (`feint_into`) and cancel into guard (`cancel_into_guard`)
##   - Poise & stagger economy + winded stamina exhaustion & deterministic 60 Hz Action FSM
##   - Canonical `CommandOps` / `GameCommand` execution + `WorldAudioBridge` / `SoundBank` cue hooks
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`), lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m9_directional_combat/2"
const MAX_SLOT := 254

const VALID_DIRECTIONS: Array[String] = ["LEFT", "RIGHT", "OVERHEAD", "THRUST"]
const VALID_STANCES: Array[String] = ["guard", "flow", "press"]
const VALID_STYLES: Array[String] = ["directional", "simple"]
const TICK_HZ := 60.0
const FEINT_STAMINA_COST := 6.0
const CANCEL_GUARD_STAMINA_COST := 4.0
const WINDED_TICKS := 72  # 1.2s exhaustion lockout when stamina hits 0

# Loaded canonical data registries
var weapons: Dictionary = {}          # weapon id -> dict
var movesets: Dictionary = {}         # family id -> dict
var heavy_mods: Dictionary = {}       # heavy_mods dict
var stances: Dictionary = {}          # stance id -> dict
var direction_bias: Dictionary = {}   # family -> {dir_lower: float}
var hit_zones: Dictionary = {}        # zone id -> mult

# Optional audio integration (non-owning references; clean detach)
var sound_bank: SoundBank = null
var audio_bridge: WorldAudioBridge = null
var audio_seed: int = 909
var audio_cue_log: Array[Dictionary] = []

# Per-slot combatant state & isolated sparring opponents
var _slots: Dictionary = {}           # int slot -> combatant dict
var _opponents: Dictionary = {}       # String "slot:<s_id>:<opp_id>" -> combatant dict
var _cue_seq: Dictionary = {}         # int slot -> int


func _init(p_seed: int = 909) -> void:
	audio_seed = p_seed
	register_command_ops()
	load_data()


## Registers M9 directional combat ops onto canonical CommandOps without editing command_ops.gd.
static func register_command_ops() -> void:
	CommandOps.register(&"m9_guard", CommandOps.Route.BUBBLE, ["dir"])
	CommandOps.register(&"m9_feint", CommandOps.Route.BUBBLE, ["dir"])
	CommandOps.register(&"m9_cancel_guard", CommandOps.Route.BUBBLE, ["dir"])
	CommandOps.register(&"m9_strike", CommandOps.Route.BUBBLE, ["target"])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


func load_data() -> Dictionary:
	weapons.clear()
	movesets.clear()
	heavy_mods.clear()
	stances.clear()
	direction_bias.clear()
	hit_zones.clear()

	var w_doc: Variant = DataRoot.load_json("combat/weapons.json")
	if w_doc is Dictionary:
		for w_v in (w_doc as Dictionary).get("melee", []):
			if w_v is Dictionary:
				var w: Dictionary = w_v
				var wid := String(w.get("id", ""))
				if wid != "":
					weapons[wid] = w

	var m_doc: Variant = DataRoot.load_json("combat/movesets.json")
	if m_doc is Dictionary:
		heavy_mods = ((m_doc as Dictionary).get("heavy_mods", {}) as Dictionary).duplicate(true)
		movesets = ((m_doc as Dictionary).get("families", {}) as Dictionary).duplicate(true)

	var st_doc: Variant = DataRoot.load_json("combat/stances.json")
	if st_doc is Dictionary:
		for s_v in (st_doc as Dictionary).get("stances", []):
			if s_v is Dictionary:
				var s: Dictionary = s_v
				var sid := String(s.get("id", ""))
				if sid != "":
					stances[sid] = s

	var im_doc: Variant = DataRoot.load_json("combat/input_modes.json")
	if im_doc is Dictionary:
		var dir_mode: Dictionary = ((im_doc as Dictionary).get("modes", {}) as Dictionary).get("directional", {})
		direction_bias = (dir_mode.get("direction_bias", {}) as Dictionary).duplicate(true)

	var hz_doc: Variant = DataRoot.load_json("combat/hit_zones.json")
	if hz_doc is Dictionary:
		for z_v in (hz_doc as Dictionary).get("zones", []):
			if z_v is Dictionary:
				var z: Dictionary = z_v
				var zid := String(z.get("id", ""))
				if zid != "":
					hit_zones[zid] = float(z.get("mult", 1.0))

	return {
		"ok": weapons.size() >= 15 and movesets.size() >= 6 and stances.size() == 3 and direction_bias.size() >= 5,
		"melee_weapons": weapons.size(),
		"movesets": movesets.size(),
		"stances": stances.size(),
	}


# ------------------------------------------------------------------ Audio Integration (SoundBank / WorldAudioBridge)

func attach_sound_bank(bank: SoundBank) -> void:
	sound_bank = bank


func attach_audio_bridge(bridge: WorldAudioBridge) -> void:
	audio_bridge = bridge
	if is_instance_valid(bridge) and is_instance_valid(bridge.sound_bank):
		sound_bank = bridge.sound_bank


func detach_audio() -> void:
	sound_bank = null
	audio_bridge = null


func _emit_audio_cue(cue: StringName, slot: int, pos: Vector3 = Vector3.ZERO, caption: String = "") -> Dictionary:
	var safe_slot := maxi(0, slot)
	var seq := int(_cue_seq.get(safe_slot, 0)) + 1
	_cue_seq[safe_slot] = seq
	var rec := {"cue": cue, "slot": safe_slot, "pos": pos, "played": false}
	var bank: SoundBank = sound_bank
	if bank == null and is_instance_valid(audio_bridge):
		bank = audio_bridge.sound_bank
	if is_instance_valid(bank):
		var u := RealmRng.draw_f01(audio_seed, safe_slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string(String(cue)), seq)
		var pitch := clampf(0.96 + u * 0.08, 0.5, 2.0)
		var receipt := bank.play_3d(cue, pos, SoundBank.BUS_SFX, audio_seed, safe_slot, pitch, 0.0, 24.0, caption)
		rec["played"] = bool(receipt.get("ok", false))
		rec["resolved_name"] = receipt.get("resolved_name", cue)
	audio_cue_log.append(rec)
	if audio_cue_log.size() > 128:
		audio_cue_log.pop_front()
	return rec


func _actor_slot(actor_ref: Variant) -> int:
	if actor_ref is int:
		return int(actor_ref)
	var a := _get_actor_ref(actor_ref)
	if a.has("player_slot"):
		return int(a["player_slot"])
	if a.has("owner_slot"):
		return int(a["owner_slot"])
	return 0


# ------------------------------------------------------------------ Direction & Weapon Helpers

static func normalize_direction(raw_dir: Variant) -> String:
	var u := String(raw_dir).strip_edges().to_upper()
	if u in VALID_DIRECTIONS:
		return u
	return ""


func legal_directions_for_weapon(weapon_id: String) -> Array[String]:
	if not weapons.has(weapon_id):
		return []
	var fam := String((weapons[weapon_id] as Dictionary).get("family", ""))
	if not movesets.has(fam):
		return []
	var dirs_dict: Dictionary = (movesets[fam] as Dictionary).get("directions", {})
	var out: Array[String] = []
	for d: String in VALID_DIRECTIONS:
		if dirs_dict.has(d.to_lower()):
			out.append(d)
	return out


func default_weapon_for_family(family: String) -> String:
	var fam := family.strip_edges().to_lower()
	var ids := weapons.keys()
	ids.sort()
	for wid: String in ids:
		if String((weapons[wid] as Dictionary).get("family", "")) == fam:
			return wid
	return "wpn.blade.arming"


func _make_combatant(id_str: String, opts: Dictionary) -> Dictionary:
	var weapon_id := String(opts.get("weapon_id", "wpn.blade.arming"))
	if not weapons.has(weapon_id):
		return {"ok": false, "error": "unknown_weapon", "weapon_id": weapon_id}
	var stance := String(opts.get("stance", "guard")).to_lower()
	if not (stance in VALID_STANCES):
		return {"ok": false, "error": "unknown_stance", "stance": stance}
	var style := String(opts.get("combat_style", "directional")).to_lower()
	if not (style in VALID_STYLES):
		return {"ok": false, "error": "unknown_combat_style", "combat_style": style}
	var hp := float(opts.get("hp", 100.0))
	var stamina := float(opts.get("stamina", 100.0))
	var poise := float(opts.get("poise", 50.0))
	if not is_valid_finite(hp) or hp <= 0.0 or not is_valid_finite(stamina) or stamina < 0.0 or not is_valid_finite(poise) or poise <= 0.0:
		return {"ok": false, "error": "invalid_vitals"}
	return {
		"ok": true,
		"data": {
			"id": id_str,
			"weapon_id": weapon_id,
			"family": String((weapons[weapon_id] as Dictionary)["family"]),
			"stance": stance,
			"combat_style": style,
			"hp": hp,
			"max_hp": hp,
			"stamina": stamina,
			"max_stamina": maxf(100.0, stamina),
			"winded_ticks": 0,
			"poise": poise,
			"max_poise": poise,
			"state": "idle",        # idle | windup | active | recover | staggered | guard_broken
			"attack_dir": "",
			"attack_heavy": false,
			"feinted_from": "",
			"state_ticks_left": 0,
			"windup_ticks": 0,
			"active_ticks": 0,
			"recover_ticks": 0,
			"guard_dir": "",
			"guard_active": false,
			"parry_window_ticks": 0,
			"riposte_window_ticks": 0,
			"riposte_mult": 1.5,
			"momentum_chain": 0,
			"feints_done": 0,
			"cancels_done": 0,
			"chambers_landed": 0,
			"staggers_inflicted": 0,
			"hits_landed": 0,
			"hits_taken": 0,
			"last_event": "",
		},
	}


# ------------------------------------------------------------------ Slot & Opponent Management

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var built := _make_combatant("slot_%d" % slot, opts)
	if not bool(built["ok"]):
		return built
	var d: Dictionary = built["data"]
	d["player_slot"] = slot
	_slots[slot] = d
	return {"ok": true, "slot": slot, "weapon_id": d["weapon_id"], "combat_style": d["combat_style"]}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	var prefix := "slot:%d:" % slot
	var drop: Array[String] = []
	for k: String in _opponents:
		if k.begins_with(prefix):
			drop.append(k)
	for dk: String in drop:
		_opponents.erase(dk)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func register_opponent(owner_slot: int, opp_id: String, opts: Dictionary = {}) -> Dictionary:
	if not _slots.has(owner_slot):
		return {"ok": false, "error": "unregistered_slot"}
	if opp_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_opponent_id"}
	var key := "slot:%d:%s" % [owner_slot, opp_id]
	var built := _make_combatant(key, opts)
	if not bool(built["ok"]):
		return built
	var d: Dictionary = built["data"]
	d["owner_slot"] = owner_slot
	d["opponent_id"] = opp_id
	_opponents[key] = d
	return {"ok": true, "actor_key": key}


func _get_actor_ref(actor_ref: Variant) -> Dictionary:
	if actor_ref is int and _slots.has(int(actor_ref)):
		return _slots[int(actor_ref)]
	if actor_ref is String or actor_ref is StringName:
		var s := String(actor_ref)
		if _opponents.has(s):
			return _opponents[s]
		var pk := _parse_slot_key(s)
		if bool(pk["ok"]) and _slots.has(int(pk["slot"])):
			return _slots[int(pk["slot"])]
	return {}


func get_combatant(actor_ref: Variant) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {}
	return a.duplicate(true)


func set_combat_style(actor_ref: Variant, style: String) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	var st := style.strip_edges().to_lower()
	if not (st in VALID_STYLES):
		return {"ok": false, "error": "unknown_combat_style"}
	a["combat_style"] = st
	return {"ok": true, "combat_style": st}


func set_stance(actor_ref: Variant, stance: String) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	var st := stance.strip_edges().to_lower()
	if not (st in VALID_STANCES):
		return {"ok": false, "error": "unknown_stance"}
	a["stance"] = st
	return {"ok": true, "stance": st}


func set_weapon(actor_ref: Variant, weapon_id: String) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	if not weapons.has(weapon_id):
		return {"ok": false, "error": "unknown_weapon", "weapon_id": weapon_id}
	a["weapon_id"] = weapon_id
	a["family"] = String((weapons[weapon_id] as Dictionary)["family"])
	return {"ok": true, "weapon_id": weapon_id, "family": a["family"]}


func set_stamina(actor_ref: Variant, amount: float) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	if not is_valid_finite(amount) or amount < 0.0:
		return {"ok": false, "error": "invalid_stamina"}
	a["stamina"] = minf(amount, float(a["max_stamina"]))
	if float(a["stamina"]) > 0.0:
		a["winded_ticks"] = 0
	return {"ok": true, "stamina": a["stamina"]}


# ------------------------------------------------------------------ CommandOps / GameCommand Entry

func execute_command(
	cmd: GameCommand,
	armour_sys: M9ArmourMaterials = null,
	defender_ref: Variant = null,
	defender_armour_slot: int = -1
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	var slot := cmd.slot
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var a: Dictionary = cmd.args
	match cmd.op:
		&"attack_press":
			var raw_d := String(a.get("dir", "RIGHT"))
			if raw_d.to_lower() == "auto":
				raw_d = "RIGHT"
			return start_attack(slot, raw_d, bool(a.get("heavy", false)))
		&"block":
			if bool(a.get("on", false)):
				return set_guard(slot, String(a.get("dir", "RIGHT")), bool(a.get("parry", true)))
			return clear_guard(slot)
		&"stance":
			return set_stance(slot, String(a.get("stance", "guard")))
		&"prefs":
			return set_combat_style(slot, String(a.get("style", "directional")))
		&"equip":
			var wid := String(a.get("weapon_id", ""))
			if wid == "":
				wid = default_weapon_for_family(String(a.get("family", "blade")))
			return set_weapon(slot, wid)
		&"m9_guard":
			return set_guard(slot, String(a.get("dir", "RIGHT")), bool(a.get("parry", true)))
		&"m9_feint":
			return feint_into(slot, String(a.get("dir", "LEFT")))
		&"m9_cancel_guard":
			return cancel_into_guard(slot, String(a.get("dir", "RIGHT")))
		&"m9_strike":
			var tgt: Variant = defender_ref if defender_ref != null else a.get("target", null)
			var arm_sl := defender_armour_slot if defender_armour_slot >= 0 else (int(tgt) if tgt is int else -1)
			return resolve_strike(slot, tgt, armour_sys, arm_sl, bool(a.get("auto_advance", true)))
		_:
			return {"ok": false, "error": "unsupported_combat_op:%s" % String(cmd.op)}


# ------------------------------------------------------------------ Directional Guard, Attack, Feint, Cancel & Tick FSM

func set_guard(actor_ref: Variant, direction: String, open_parry_window := true) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	var ndir := normalize_direction(direction)
	if ndir == "":
		return {"ok": false, "error": "invalid_direction", "direction": direction}
	if String(a["state"]) in ["staggered", "guard_broken", "active", "recover"]:
		return {"ok": false, "error": "cannot_guard_in_state", "state": String(a["state"])}

	a["guard_dir"] = ndir
	a["guard_active"] = true
	a["state"] = "idle"
	a["attack_dir"] = ""
	a["state_ticks_left"] = 0
	if open_parry_window:
		var st_mods: Dictionary = (stances[String(a["stance"])] as Dictionary).get("mods", {})
		var wpn: Dictionary = weapons[String(a["weapon_id"])]
		var parry_s := float(st_mods.get("parry_window", 0.14)) * float(wpn.get("parry", 1.0))
		a["parry_window_ticks"] = maxi(6, int(round(parry_s * TICK_HZ)))
	else:
		a["parry_window_ticks"] = 0
	return {
		"ok": true,
		"guard_dir": ndir,
		"parry_window_ticks": int(a["parry_window_ticks"]),
	}


func clear_guard(actor_ref: Variant) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	a["guard_dir"] = ""
	a["guard_active"] = false
	a["parry_window_ticks"] = 0
	return {"ok": true}


func start_attack(actor_ref: Variant, direction: String, is_heavy := false) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	var ndir := normalize_direction(direction)
	if ndir == "":
		return {"ok": false, "error": "invalid_direction", "direction": direction}
	var wid := String(a["weapon_id"])
	if not (ndir in legal_directions_for_weapon(wid)):
		return {"ok": false, "error": "illegal_weapon_direction", "weapon_id": wid, "direction": ndir}
	if int(a["winded_ticks"]) > 0:
		return {"ok": false, "error": "actor_winded", "winded_ticks": int(a["winded_ticks"])}
	if String(a["state"]) in ["staggered", "guard_broken", "active", "recover"]:
		return {"ok": false, "error": "actor_busy", "state": String(a["state"])}

	var wpn: Dictionary = weapons[wid]
	var fam := String(wpn["family"])
	var mv: Dictionary = ((movesets[fam] as Dictionary)["directions"] as Dictionary)[ndir.to_lower()]
	var st_mods: Dictionary = (stances[String(a["stance"])] as Dictionary).get("mods", {})

	var stam_cost := float(mv["stamina"]) * float(wpn.get("stamina", 1.0)) * float(st_mods.get("attack_stamina", 1.0))
	if is_heavy:
		stam_cost *= float(heavy_mods.get("stamina", 2.2))
	if float(a["stamina"]) <= 0.0 or float(a["stamina"]) < stam_cost:
		return {
			"ok": false,
			"error": "insufficient_stamina",
			"stamina_available": float(a["stamina"]),
			"stamina_cost": snappedf(stam_cost, 0.01),
		}

	var spd := maxf(0.4, float(wpn.get("speed", 1.0)) * float(st_mods.get("attack_speed", 1.0)))
	var w_s := float(mv["windup"]) / spd
	var act_s := float(mv["active"]) / spd
	var rec_s := float(mv["recover"]) / spd
	if is_heavy:
		w_s *= float(heavy_mods.get("windup", 1.8))
		act_s *= float(heavy_mods.get("active", 1.15))
		rec_s *= float(heavy_mods.get("recover", 1.35))

	a["stamina"] = maxf(0.0, float(a["stamina"]) - stam_cost)
	if float(a["stamina"]) <= 0.001:
		a["winded_ticks"] = WINDED_TICKS
	a["guard_active"] = false
	a["guard_dir"] = ""
	a["parry_window_ticks"] = 0
	a["state"] = "windup"
	a["attack_dir"] = ndir
	a["attack_heavy"] = is_heavy
	a["feinted_from"] = ""
	a["windup_ticks"] = maxi(4, int(round(w_s * TICK_HZ)))
	a["active_ticks"] = maxi(3, int(round(act_s * TICK_HZ)))
	a["recover_ticks"] = maxi(6, int(round(rec_s * TICK_HZ)))
	a["state_ticks_left"] = int(a["windup_ticks"])

	var swing_cue: StringName = WorldAudioBridge.WEAPON_SWING_CUES.get(fam, &"wpn_swing_blade")
	_emit_audio_cue(swing_cue, _actor_slot(actor_ref))

	return {
		"ok": true,
		"state": "windup",
		"attack_dir": ndir,
		"is_heavy": is_heavy,
		"stamina_cost": snappedf(stam_cost, 0.01),
		"stamina_remaining": snappedf(float(a["stamina"]), 0.01),
		"windup_ticks": int(a["windup_ticks"]),
		"active_ticks": int(a["active_ticks"]),
		"recover_ticks": int(a["recover_ticks"]),
	}


## Mid-windup directional feint (`input_modes.json`: windup only, +6 stamina, switches swing direction).
func feint_into(actor_ref: Variant, new_direction: String) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	var ndir := normalize_direction(new_direction)
	if ndir == "":
		return {"ok": false, "error": "invalid_direction", "direction": new_direction}
	if String(a["state"]) != "windup":
		return {"ok": false, "error": "feint_only_in_windup", "state": String(a["state"])}
	var old_dir := String(a["attack_dir"])
	if ndir == old_dir:
		return {"ok": false, "error": "feint_same_direction", "direction": ndir}
	var wid := String(a["weapon_id"])
	if not (ndir in legal_directions_for_weapon(wid)):
		return {"ok": false, "error": "illegal_weapon_direction", "weapon_id": wid, "direction": ndir}
	var fam := String(a["family"])
	if bool(a["attack_heavy"]) and bool(((movesets[fam] as Dictionary).get("heavy", {}) as Dictionary).get("no_cancel", false)):
		return {"ok": false, "error": "committed_heavy_no_cancel"}
	if float(a["stamina"]) < FEINT_STAMINA_COST:
		return {
			"ok": false,
			"error": "insufficient_stamina_for_feint",
			"stamina_available": float(a["stamina"]),
			"feint_cost": FEINT_STAMINA_COST,
		}

	var wpn: Dictionary = weapons[wid]
	var mv: Dictionary = ((movesets[fam] as Dictionary)["directions"] as Dictionary)[ndir.to_lower()]
	var st_mods: Dictionary = (stances[String(a["stance"])] as Dictionary).get("mods", {})
	var spd := maxf(0.4, float(wpn.get("speed", 1.0)) * float(st_mods.get("attack_speed", 1.0)))

	a["stamina"] = maxf(0.0, float(a["stamina"]) - FEINT_STAMINA_COST)
	a["feinted_from"] = old_dir
	a["attack_dir"] = ndir
	a["attack_heavy"] = false
	a["feints_done"] = int(a["feints_done"]) + 1
	a["windup_ticks"] = maxi(4, int(round((float(mv["windup"]) / spd) * 0.85 * TICK_HZ)))
	a["active_ticks"] = maxi(3, int(round((float(mv["active"]) / spd) * TICK_HZ)))
	a["recover_ticks"] = maxi(6, int(round((float(mv["recover"]) / spd) * TICK_HZ)))
	a["state_ticks_left"] = int(a["windup_ticks"])
	a["last_event"] = "feint:%s->%s" % [old_dir, ndir]

	return {
		"ok": true,
		"feinted_from": old_dir,
		"attack_dir": ndir,
		"feint_stamina_cost": FEINT_STAMINA_COST,
		"stamina_remaining": snappedf(float(a["stamina"]), 0.01),
		"windup_ticks": int(a["windup_ticks"]),
	}


## Cancels an uncommitted windup directly into directional guard (`GAME_PLAN.md §4.6`).
func cancel_into_guard(actor_ref: Variant, guard_direction: String) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	if String(a["state"]) != "windup":
		return {"ok": false, "error": "cancel_only_in_windup", "state": String(a["state"])}
	var fam := String(a["family"])
	if bool(a["attack_heavy"]) and bool(((movesets[fam] as Dictionary).get("heavy", {}) as Dictionary).get("no_cancel", false)):
		return {"ok": false, "error": "committed_heavy_no_cancel"}
	if float(a["stamina"]) < CANCEL_GUARD_STAMINA_COST:
		return {"ok": false, "error": "insufficient_stamina_for_cancel"}
	a["stamina"] = maxf(0.0, float(a["stamina"]) - CANCEL_GUARD_STAMINA_COST)
	a["cancels_done"] = int(a["cancels_done"]) + 1
	a["last_event"] = "cancel_to_guard:" + normalize_direction(guard_direction)
	return set_guard(actor_ref, guard_direction, true)


func step_actor_ticks(actor_ref: Variant, ticks: int) -> Dictionary:
	var a := _get_actor_ref(actor_ref)
	if a.is_empty():
		return {"ok": false, "error": "unknown_actor"}
	if ticks < 0:
		return {"ok": false, "error": "negative_ticks"}
	for _i in ticks:
		if int(a["parry_window_ticks"]) > 0:
			a["parry_window_ticks"] = int(a["parry_window_ticks"]) - 1
		if int(a["riposte_window_ticks"]) > 0:
			a["riposte_window_ticks"] = int(a["riposte_window_ticks"]) - 1
		if int(a["winded_ticks"]) > 0:
			a["winded_ticks"] = int(a["winded_ticks"]) - 1
		var st := String(a["state"])
		if st != "idle":
			var left := int(a["state_ticks_left"]) - 1
			if left <= 0:
				if st == "windup":
					a["state"] = "active"
					a["state_ticks_left"] = int(a["active_ticks"])
				elif st == "active":
					a["state"] = "recover"
					a["state_ticks_left"] = int(a["recover_ticks"])
				else:
					if st == "staggered":
						a["poise"] = float(a["max_poise"])
					a["state"] = "idle"
					a["state_ticks_left"] = 0
					a["attack_dir"] = ""
					a["feinted_from"] = ""
			else:
				a["state_ticks_left"] = left
		else:
			var st_mods: Dictionary = (stances[String(a["stance"])] as Dictionary).get("mods", {})
			if int(a["winded_ticks"]) == 0:
				var reg := (24.0 / TICK_HZ) * float(st_mods.get("stamina_regen", 1.0))
				a["stamina"] = minf(float(a["max_stamina"]), float(a["stamina"]) + reg)
			a["poise"] = minf(float(a["max_poise"]), float(a["poise"]) + (12.0 / TICK_HZ))
	return {"ok": true, "state": String(a["state"]), "state_ticks_left": int(a["state_ticks_left"])}


## Resolves a directional melee strike between `attacker_ref` and `defender_ref`.
func resolve_strike(
	attacker_ref: Variant,
	defender_ref: Variant,
	armour_sys: M9ArmourMaterials = null,
	defender_armour_slot: int = -1,
	auto_advance_windup := true
) -> Dictionary:
	var atk := _get_actor_ref(attacker_ref)
	var def := _get_actor_ref(defender_ref)
	if atk.is_empty() or def.is_empty():
		return {"ok": false, "error": "unknown_actor"}

	if auto_advance_windup and String(atk["state"]) == "windup":
		var wt := int(atk["state_ticks_left"])
		step_actor_ticks(attacker_ref, wt)
	if String(atk["state"]) != "active":
		return {"ok": false, "error": "attacker_not_in_active_frames", "state": String(atk["state"])}

	var atk_dir := String(atk["attack_dir"])
	var def_dir := String(def["guard_dir"])
	var def_guarding := bool(def["guard_active"]) and not (String(def["state"]) in ["staggered", "guard_broken"])
	var style := String(def["combat_style"])

	var wpn: Dictionary = weapons[String(atk["weapon_id"])]
	var fam := String(wpn["family"])
	var mv: Dictionary = ((movesets[fam] as Dictionary)["directions"] as Dictionary)[atk_dir.to_lower()]
	var uses := String(mv.get("uses", "swing"))
	var dmg_table: Dictionary = wpn.get(uses, wpn.get("swing", {"cut": 16}))
	var bias_map: Dictionary = direction_bias.get(fam, {})
	var dir_mult := float(bias_map.get(atk_dir.to_lower(), 1.0))
	var atk_st_mods: Dictionary = (stances[String(atk["stance"])] as Dictionary).get("mods", {})
	var st_dmg := float(atk_st_mods.get("damage", 1.0))
	var heavy_mult := float(heavy_mods.get("dmg", 1.75)) if bool(atk["attack_heavy"]) else 1.0
	var riposte_used := int(atk["riposte_window_ticks"]) > 0
	var riposte_mult := float(atk["riposte_mult"]) if riposte_used else 1.0
	var zone := "head" if atk_dir == "OVERHEAD" else "torso"
	var zone_mult := float(hit_zones.get(zone, 1.0))
	var total_mult := float(mv.get("dmg", 1.0)) * dir_mult * st_dmg * heavy_mult * riposte_mult * zone_mult

	var raw_by_type := {}
	var raw_total := 0.0
	for dtype: String in dmg_table:
		var v := float(dmg_table[dtype]) * total_mult
		raw_by_type[dtype] = v
		raw_total += v

	var poise_dmg := 10.0 * float(wpn.get("poise", 1.0)) * float(mv.get("poise", 1.0)) * float(atk_st_mods.get("poise_damage", 1.0))
	if bool(atk["attack_heavy"]):
		poise_dmg *= float(heavy_mods.get("poise", 2.2))

	var matched := def_guarding and ((style == "simple") or (def_dir == atk_dir))

	# 1. Directional Parry / Chamber (matched guard inside parry window)
	if matched and int(def["parry_window_ticks"]) > 0 and not riposte_used:
		atk["state"] = "staggered"
		atk["state_ticks_left"] = 27
		atk["attack_dir"] = ""
		atk["momentum_chain"] = 0
		atk["last_event"] = "staggered_by_chamber"

		var is_blade_guard := String(def["family"]) == "blade" and String(def["stance"]) == "guard"
		def["riposte_window_ticks"] = 48 if is_blade_guard else 36
		def["riposte_mult"] = 1.7 if is_blade_guard else 1.5
		def["chambers_landed"] = int(def["chambers_landed"]) + 1
		def["last_event"] = "chamber_parry:" + atk_dir

		_emit_audio_cue(&"combat_parry", _actor_slot(defender_ref), Vector3.ZERO, "[Chamber parry!]")

		return {
			"ok": true,
			"outcome": "chamber_parry",
			"blocked": true,
			"chambered": true,
			"attack_dir": atk_dir,
			"guard_dir": def_dir,
			"hp_damage": 0.0,
			"poise_damage": 0.0,
			"attacker_staggered": true,
			"defender_staggered": false,
			"attacker_stagger_ticks": 27,
			"defender_riposte_window_ticks": int(def["riposte_window_ticks"]),
			"defender_riposte_mult": float(def["riposte_mult"]),
			"feinted_from": String(atk["feinted_from"]),
		}

	# 2. Clean Directional Block (matched guard outside parry window)
	if matched and not riposte_used:
		var def_st_mods: Dictionary = (stances[String(def["stance"])] as Dictionary).get("mods", {})
		var mode_stam := 1.0 if style == "directional" else 1.25
		var block_cost := raw_total * 0.9 * float(def_st_mods.get("block_stamina", 1.0)) * mode_stam
		var chip := 0.0 if style == "directional" else 0.10

		atk["state"] = "recover"
		atk["state_ticks_left"] = int(atk["recover_ticks"])

		if block_cost > float(def["stamina"]):
			def["stamina"] = 0.0
			def["winded_ticks"] = WINDED_TICKS
			def["state"] = "guard_broken"
			def["state_ticks_left"] = 54
			def["guard_active"] = false
			def["guard_dir"] = ""
			def["last_event"] = "guard_broken"
			_emit_audio_cue(&"clang_metal", _actor_slot(defender_ref), Vector3.ZERO, "[Guard broken!]")
			return {
				"ok": true,
				"outcome": "guard_broken",
				"blocked": false,
				"chambered": false,
				"attack_dir": atk_dir,
				"guard_dir": def_dir,
				"hp_damage": 0.0,
				"poise_damage": snappedf(poise_dmg, 0.01),
				"attacker_staggered": false,
				"defender_staggered": true,
			}

		def["stamina"] = maxf(0.0, float(def["stamina"]) - block_cost)
		var chip_dmg := raw_total * chip
		def["hp"] = maxf(0.0, float(def["hp"]) - chip_dmg)
		def["last_event"] = "directional_block:" + atk_dir
		_emit_audio_cue(&"clang_metal", _actor_slot(defender_ref))
		return {
			"ok": true,
			"outcome": "directional_block",
			"blocked": true,
			"chambered": false,
			"attack_dir": atk_dir,
			"guard_dir": def_dir,
			"hp_damage": snappedf(chip_dmg, 0.01),
			"block_stamina_cost": snappedf(block_cost, 0.01),
			"attacker_staggered": false,
			"defender_staggered": false,
		}

	# 3. Unblocked / Mismatched Guard Hit (through Armour-as-Materials + Poise/Stagger!)
	var final_dmg := raw_total
	var armour_res := {}
	var armour_mat := "flesh"
	if armour_sys != null and defender_armour_slot >= 0 and armour_sys.has_slot(defender_armour_slot):
		armour_mat = armour_sys.audio_material_for_slot(defender_armour_slot, zone)
		armour_res = armour_sys.mitigate_physical(defender_armour_slot, zone, raw_by_type, float(wpn.get("ap", 0.0)))
		if bool(armour_res.get("ok", false)):
			final_dmg = float(armour_res["final_damage"])

	var def_st_mods: Dictionary = (stances[String(def["stance"])] as Dictionary).get("mods", {})
	var eff_poise_dmg := poise_dmg / maxf(0.5, float(def_st_mods.get("poise", 1.0)))
	def["poise"] = maxf(0.0, float(def["poise"]) - eff_poise_dmg)
	var def_staggered := false
	if float(def["poise"]) <= 0.0:
		def_staggered = true
		def["state"] = "staggered"
		def["state_ticks_left"] = 27
		def["guard_active"] = false
		def["guard_dir"] = ""
		def["parry_window_ticks"] = 0
		atk["staggers_inflicted"] = int(atk["staggers_inflicted"]) + 1

	var feinted_from := String(atk["feinted_from"])
	def["hp"] = maxf(0.0, float(def["hp"]) - final_dmg)
	def["hits_taken"] = int(def["hits_taken"]) + 1
	def["last_event"] = "staggered_by:" + atk_dir if def_staggered else "hit_by:" + atk_dir
	atk["hits_landed"] = int(atk["hits_landed"]) + 1
	atk["momentum_chain"] = int(atk["momentum_chain"]) + 1
	atk["riposte_window_ticks"] = 0
	atk["state"] = "recover"
	atk["state_ticks_left"] = int(atk["recover_ticks"])
	atk["feinted_from"] = ""
	atk["last_event"] = ("feint_hit:" + atk_dir) if feinted_from != "" else ("directional_hit:" + atk_dir)

	var hit_cue: StringName = WorldAudioBridge.ARMOUR_HIT_CUES.get(armour_mat, &"hit_flesh")
	_emit_audio_cue(hit_cue, _actor_slot(defender_ref))

	return {
		"ok": true,
		"outcome": "feint_hit" if feinted_from != "" else ("riposte_hit" if riposte_used else "directional_hit"),
		"blocked": false,
		"chambered": false,
		"attack_dir": atk_dir,
		"guard_dir": def_dir,
		"guard_mismatched": def_guarding and (def_dir != atk_dir),
		"feinted_from": feinted_from,
		"riposte_used": riposte_used,
		"zone": zone,
		"raw_damage": snappedf(raw_total, 0.01),
		"hp_damage": snappedf(final_dmg, 0.01),
		"poise_damage": snappedf(eff_poise_dmg, 0.01),
		"defender_poise_remaining": snappedf(float(def["poise"]), 0.01),
		"defender_hp_remaining": snappedf(float(def["hp"]), 0.01),
		"attacker_staggered": false,
		"defender_staggered": def_staggered,
		"armour_material": armour_mat,
		"armour_mitigation": armour_res,
	}


# ------------------------------------------------------------------ Hashing & Lossless $i64 Persistence

func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	var prefix := "slot:%d:" % slot
	var my_opps := {}
	for k: String in _opponents:
		if k.begins_with(prefix):
			my_opps[k] = _opponents[k]
	return RealmRng.hash_variant({"slot": _serialize_slot(slot), "opponents": my_opps})


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func _serialize_slot(slot: int) -> Dictionary:
	var sd: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	sd["slot_i64"] = RealmRng.to_hex64(slot)
	return sd


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	var opps_out := {}
	var okeys := _opponents.keys()
	okeys.sort()
	for k: String in okeys:
		opps_out[k] = (_opponents[k] as Dictionary).duplicate(true)
	return {
		"format": SCHEMA_FORMAT,
		"slots": slots_out,
		"opponents": opps_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_combat_format"}
	if not (d.get("slots", null) is Dictionary) or not (d.get("opponents", null) is Dictionary):
		return {"ok": false, "error": "missing_combat_tables"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var slot_i := int(pk["slot"])
		var p_hex := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_hex["ok"]) or int(p_hex["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		sd.erase("slot_i64")
		if not (String(sd.get("combat_style", "")) in VALID_STYLES):
			return {"ok": false, "error": "invalid_combat_style"}
		if not (String(sd.get("stance", "")) in VALID_STANCES):
			return {"ok": false, "error": "invalid_stance"}
		if not weapons.has(String(sd.get("weapon_id", ""))):
			return {"ok": false, "error": "unknown_weapon"}
		if not is_valid_finite(sd.get("hp", null)) or not is_valid_finite(sd.get("stamina", null)):
			return {"ok": false, "error": "invalid_combat_vitals"}
		sd["player_slot"] = slot_i
		_intify_combatant(sd)
		new_slots[slot_i] = sd

	var new_opps := {}
	for ok_k: String in (d["opponents"] as Dictionary):
		var ov: Variant = (d["opponents"] as Dictionary)[ok_k]
		if not (ov is Dictionary):
			return {"ok": false, "error": "opponent_not_dict"}
		var od: Dictionary = (ov as Dictionary).duplicate(true)
		if not weapons.has(String(od.get("weapon_id", ""))):
			return {"ok": false, "error": "unknown_opponent_weapon"}
		od["owner_slot"] = int(od.get("owner_slot", 0))
		_intify_combatant(od)
		new_opps[ok_k] = od

	_slots = new_slots
	_opponents = new_opps
	return {"ok": true}


func _intify_combatant(c: Dictionary) -> void:
	for ik: String in [
		"winded_ticks", "state_ticks_left", "windup_ticks", "active_ticks", "recover_ticks",
		"parry_window_ticks", "riposte_window_ticks", "momentum_chain",
		"feints_done", "cancels_done", "chambers_landed", "staggers_inflicted",
		"hits_landed", "hits_taken",
	]:
		c[ik] = int(c.get(ik, 0))
