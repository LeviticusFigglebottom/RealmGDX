class_name ValleyBattle
extends Node3D
## Lane M: the instanced battle in the Living Valley (GAME_PLAN §4.5: "Inside the Bubble, a battle is instantiated
## around the player with real soldiers, and only that slice is simulated physically. Both paths feed results back
## the same way"; P5: no unit selection, no tactical map - the player fights in it and shouts at his war band).
##
## TRIGGER  once per Chronicle step (hourly) RealmBattle.find_meeting: two hostile hosts within reach of the local
##          slot's settlement and about to fight, or the host the slot marches with (`march_with`, the muster card's
##          "March with the levy") meeting an enemy host. Dev/test entry: `force(slot, ours, theirs)`.
## FIELD    an open spot 22-40 m from the player (ValleyWorld ground height, flattest of 12, off water and the
##          town's landmarks); two lines 14 m apart, the player's side between him and the field.
## SLICE    RealmBattle.slice_sizes from the two hosts' Chronicle troops ("Slice of 406 vs 310: 14 vs 11 here");
##          every soldier is a ValleyCombatEncounters fighter (the bandits' spawn, body, collider and CombatBrain row:
##          bandit_skirmisher, every fourth a bandit_cleaver). Side "b" fights the player, his war band and side "a";
##          side "a" fights side "b" only (encounters.battle_rows_fn). A soldier's blow on a soldier is resolved by
##          rule on its first ACTIVE frame (apply_ally_melee_hit: armour, shield, poise, fall), a blow on the player or
##          a war band member is the shared swept blow (RigActor.receive_hit). The war band fights side "b" on its
##          own shouts (HOSTILE_KINDS). The valley's levied residents (RealmWatch) march in side "a" by name.
## ROUT     a side that has lost half its men breaks: the rest flee to the rear and leave the field (counted lost).
## BOUND    the player's and his band's kills count in the slice sent back only up to a cap scaled by his standing;
##          a slice won only by kills above it is sent undecided (WarTip, data/combat/warband.json war_tip).
## FEEDBACK one side gone (dead or fled) or the player farther than politics.battle_leave_m: RealmBattle.close ->
##          OP_P_BATTLE (the Chronicle's own rule moves troops, morale, the loser's retreat; EK_BATTLE at the valley
##          is the F11 book's annal); kills by the player and the band are Kill deeds in Belorgard's store (the band's
##          as today, the player's here); the notice, the board, the levy's fallen by name (RealmWatch).
## SAVE     not saved: a save made mid-battle keeps the Chronicle's hold on the two hosts; after a load no
##          ValleyBattle fights them and the hold is released untouched (OUT_ABANDONED), so the Chronicle settles
##          the battle by its own path. Documented refusal to restore a slice.
## MULTIPLAYER_READY: commands name the slot that opened the battle; notices go to every slot in the valley. Draws:
## none of its own (the encounters' and the band's RealmRng only).

const NODE_NAME := "ValleyBattle"
const ID_PREFIX := "battle_"
const LINE_GAP_M := 14.0
const FILE_M := 1.9
const PER_RANK := 8
const ROUT_LOSS := 0.5
const FLEE_M := 34.0
const CORPSE_CLEAR_S := 20.0
const ROW_SLOT_BASE := 7000
## The lines dress for this long before they advance (the player and his band take their place).
const DRESS_S := 4.0
const E := preload("res://people/people_enums.gd")

var host: Node = null
var auto_tick := true
var auto_trigger := true
var sim_time := 0.0
var marching: Dictionary = {}          # slot -> Chronicle army id the slot marches with
var battle: Dictionary = {}            # the battle on the field ({} = none)
var soldiers: Dictionary = {}          # soldier id -> {side, name, levy_key, person, dead, fled, killer}
var history: Array = []                # closed battles' summaries (newest last)
var perf := {"ticks": 0, "usec_total": 0, "usec_max": 0}
var _rb: RealmBattle = null
var _last_tick := -1
var _seq := 0
var _rows_t := -1.0
var _rows_a: Array = []
var _rows_b: Array = []
var _slot_of_row: Dictionary = {}      # row slot -> soldier id
var _enc_bound: Object = null


static func of(p_host: Node) -> ValleyBattle:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyBattle:
		return n as ValleyBattle
	var vb := ValleyBattle.new()
	vb.name = NODE_NAME
	vb.host = p_host
	p_host.add_child(vb)
	return vb


func _exit_tree() -> void:
	var enc := _enc_bound as ValleyCombatEncounters if is_instance_valid(_enc_bound) else null
	if enc != null:
		if enc.battle_rows_fn == Callable(self, &"rows_for"):
			enc.battle_rows_fn = Callable()
		if enc.combat_hit.is_connected(_on_player_hit):
			enc.combat_hit.disconnect(_on_player_hit)
		if enc.ally_hit.is_connected(_on_ally_hit):
			enc.ally_hit.disconnect(_on_ally_hit)


func _session() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func realm_battle() -> RealmBattle:
	var s := _session()
	if s == null:
		return null
	if _rb == null or _rb.session != s:
		_rb = RealmBattle.new(s)
	return _rb


func _enc() -> ValleyCombatEncounters:
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	return e as ValleyCombatEncounters if e != null and is_instance_valid(e) else null


func _bind() -> ValleyCombatEncounters:
	var enc := _enc()
	if enc != null and enc != _enc_bound:
		_enc_bound = enc
		enc.battle_rows_fn = rows_for
		if not enc.combat_hit.is_connected(_on_player_hit):
			enc.combat_hit.connect(_on_player_hit)
		if not enc.ally_hit.is_connected(_on_ally_hit):
			enc.ally_hit.connect(_on_ally_hit)
	return enc


func local_slot() -> int:
	return int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0


func _leader_pos(slot: int) -> Vector3:
	var wb := host.get_node_or_null(ValleyWarBand.NODE_NAME) as ValleyWarBand if host != null else null
	var a: RigActor = wb.leader(slot) if wb != null else null
	if a == null and host != null:
		a = host.get(&"player_actor") as RigActor
	return a.global_position if a != null and is_instance_valid(a) else Vector3.ZERO


## Cloud SK (tactics): a perk of the slot who leads the player's side, at band scope (SkillBook.fx); `ident` with no book.
static func tactic(s: Object, slot: int, key: String, ident: float) -> float:
	var bk := SkillBook.of(s) if s != null else null
	return bk.fx(slot, key, "band") if bk != null else ident


func _fx(slot: int, key: String, ident: float) -> float:
	return tactic(_session(), slot, key, ident)


## The share of side `si`'s men down at which it breaks when `slot` leads side 0: half, held longer by
## tactics.hold_add (his side) or broken sooner by tactics.break_add (theirs).
static func rout_loss_of(s: Object, slot: int, si: int) -> float:
	if si == 0:
		return clampf(ROUT_LOSS + tactic(s, slot, "tactics.hold_add", 0.0), 0.1, 0.9)
	return clampf(ROUT_LOSS - tactic(s, slot, "tactics.break_add", 0.0), 0.1, 0.9)


func rout_loss_for(slot: int, si: int) -> float:
	return rout_loss_of(_session(), slot, si)


## Men on the slot's side when a field is set: `n` + tactics.slice_add, never past `cap`.
static func slice_of(s: Object, slot: int, n: int, cap: int) -> int:
	return clampi(n + roundi(tactic(s, slot, "tactics.slice_add", 0.0)), n, maxi(n, cap))


func slice_bonus(slot: int, n: int, cap: int) -> int:
	return slice_of(_session(), slot, n, cap)


## Of `lost` men of the slot's side, how many the Chronicle is told were lost (tactics.spared_frac come home wounded).
static func lost_sent_of(s: Object, slot: int, lost: int) -> int:
	return lost - int(floor(float(lost) * tactic(s, slot, "tactics.spared_frac", 0.0)))


## Seconds the enemy line (side b) stands dressing before it comes on: DRESS_S + tactics.ambush_s.
static func enemy_dress_of(s: Object, slot: int) -> float:
	return DRESS_S + tactic(s, slot, "tactics.ambush_s", 0.0)


func lost_sent(slot: int, lost: int) -> int:
	return lost_sent_of(_session(), slot, lost)


func is_active() -> bool:
	return not battle.is_empty() and not bool(battle.get("closed", false))


# ------------------------------------------------------------------ the trigger

## The muster card's "March with the levy": `slot` follows its realm's host; when it meets an enemy host the battle
## is instanced around him wherever he stands. `army_id` 0 stops.
func march_with(slot: int, army_id: int) -> void:
	if army_id == 0:
		marching.erase(slot)
	else:
		marching[slot] = army_id


func frame(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if auto_tick:
		tick(dt)


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:196")
	var step := clampf(dt, 0.0, 0.1)
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:197")
	sim_time += step
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:198")
	if battle.is_empty():
		_maybe_trigger()
		return
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:201")
	if _reloaded():
		abandon_on_load()
		return
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:204")
	if _in_dungeon():
		return
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:206")
	_tick_field(step)
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:207")
	var us := Time.get_ticks_usec() - us0
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:208")
	perf.ticks = int(perf.ticks) + 1
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:209")
	perf.usec_total = int(perf.usec_total) + us
	zzt = LoadTrace.zz(zzt, "valley_battle.gd tick:210")
	perf.usec_max = maxi(int(perf.usec_max), us)


func _maybe_trigger() -> void:
	var s := _session()
	if s == null or s.get(&"chronicle") == null:
		return
	var now := int(s.chronicle.call(&"get_tick"))
	if now == _last_tick:
		return
	_last_tick = now
	var rb := realm_battle()
	rb.release_orphans(local_slot())               # a load of a save made mid-battle (see SAVE)
	if not auto_trigger or _in_dungeon():
		return
	var slot := local_slot()
	# Cloud U: "March with the levy" opens the battle only while the slot is on the road with the host
	# (ValleyWarCampaign's march); one asleep at the inn or at the forge hears the news instead.
	var on_road := ValleyWarCampaign.on_march(host, slot) if host != null else true
	var m := rb.find_meeting(slot, int(marching.get(slot, 0)) if on_road else 0)
	if not m.is_empty():
		open_battle(slot, m)


## Dev/test entry: instance the battle of real Chronicle hosts `ours` and `theirs` around `slot` now (0, 0: the
## valley realm's host and the nearest host of a realm at war with it). Returns open_battle's result.
func force(slot: int, ours: int = 0, theirs: int = 0) -> Dictionary:
	var rb := realm_battle()
	if rb == null:
		return {"ok": false, "reason": "no_session"}
	var m := rb.valley_pair(slot) if ours == 0 else {"ours": ours, "theirs": theirs, "why": "forced"}
	if m.is_empty():
		return {"ok": false, "reason": "no_pair"}
	var hosts := rb.armies()
	m["our_realm"] = int((hosts.get(int(m.ours), {}) as Dictionary).get("owner", 0))
	m["their_realm"] = int((hosts.get(int(m.theirs), {}) as Dictionary).get("owner", 0))
	m["why"] = "forced"
	return open_battle(slot, m)


# ------------------------------------------------------------------ opening the field

func open_battle(slot: int, m: Dictionary) -> Dictionary:
	if is_active():
		return {"ok": false, "reason": "busy"}
	var enc := _bind()
	var rb := realm_battle()
	if enc == null or rb == null:
		return {"ok": false, "reason": "no_field"}
	var hosts := rb.armies()
	var a: Dictionary = hosts.get(int(m.ours), {})
	var b: Dictionary = hosts.get(int(m.theirs), {})
	if a.is_empty() or b.is_empty():
		return {"ok": false, "reason": "bad_army"}
	var op := rb.open(slot, int(m.ours), int(m.theirs))
	if not bool(op.ok):
		return op
	_seq += 1
	var sizes := rb.slice_sizes(int(a.troops), int(b.troops))
	sizes[0] = slice_bonus(slot, int(sizes[0]), int(a.troops))   # cloud SK: tactics.slice_add
	var lp := _leader_pos(slot)
	var field := pick_field(lp)
	var center: Vector3 = field[0]
	var dir: Vector3 = field[1]
	var realms := {}
	for r_v: Variant in _session().chronicle.call(&"get_realms"):
		realms[int((r_v as Dictionary)["id"])] = r_v
	var rw: RealmWatch = _session().get(&"realm_watch") as RealmWatch
	battle = {"seq": _seq, "slot": slot, "ours": int(m.ours), "theirs": int(m.theirs), "why": String(m.get("why", "")),
		"our_realm": int(a.owner), "their_realm": int(b.owner), "troops": [int(a.troops), int(b.troops)],
		"morale": [float(a.get("morale", 1.0)), float(b.get("morale", 1.0))],
		"n": [int(sizes[0]), int(sizes[1])], "center": center, "dir": dir, "t0": sim_time,
		"realm_names": [String((realms.get(int(a.owner), {}) as Dictionary).get("name", "the realm")),
			String((realms.get(int(b.owner), {}) as Dictionary).get("name", "the enemy"))],
		"leaders": [RealmWatch._leader_name(a), RealmWatch._leader_name(b)], "routed": "", "closed": false,
		"player_kills": 0, "band_kills": 0, "soldier_kills": 0, "deeds": [], "levy": [],
		"ch_id": (_session().chronicle as Object).get_instance_id(), "tick0": int(_session().chronicle.call(&"get_tick")),
		"rout_at": [rout_loss_for(slot, 0), rout_loss_for(slot, 1)], "dress_b": enemy_dress_of(_session(), slot)}
	soldiers.clear()
	_slot_of_row.clear()
	# The valley's own levy marches in the player's line, by name (RealmWatch's roll for this host).
	var levy_names: Array = []
	if rw != null and rw.levies.has(int(m.ours)):
		var lv: Dictionary = rw.levies[int(m.ours)]
		for i in (lv.marched as Array).size():
			var key := String(lv.marched[i])
			if String(rw.absent_keys.get(key, "")) == "levy":
				levy_names.append([key, String(lv.names[i])])
	var cult_b := _culture_for(int(b.owner))
	for side_i in 2:
		var n := int(sizes[side_i])
		for k in n:
			var sid := "%s%d_%s_%02d" % [ID_PREFIX, _seq, "a" if side_i == 0 else "b", k]
			var levy: Array = levy_names[k] if side_i == 0 and k < levy_names.size() else []
			var spot := _line_spot(center, dir, side_i, k, n)
			_spawn(enc, sid, side_i, k, spot, dir, levy, cult_b)
	if not levy_names.is_empty():
		battle["levy"] = levy_names.slice(0, int(sizes[0]))
	var vars := _vars()
	battle["open_text"] = rw.battle_notice("battle|%d|%d|%d" % [int(m.ours), int(m.theirs), _seq], "battle", "battle_open", vars,
		int(a.owner), int(_session().active_settlement_id), 0.85) if rw != null else ""
	_caption(String(battle.open_text))
	return {"ok": true, "n": battle.n.duplicate(), "troops": battle.troops.duplicate(), "center": center, "text": battle.open_text}


## A local fight with no Chronicle host on one side (a siege's assault on the walls, ValleySiege): the same field,
## soldiers, rows, rout and deeds as an instanced battle, but nothing is held or sent through OP_P_BATTLE; when it
## closes `d.on_battle_over` (outcome, lost, battle) is called and the caller writes the consequence. d: {names [a, b],
## leaders [a, b], n [a, b], realms [a, b], why, center (Vector3, optional), dir (optional), on_battle_over (Callable)}.
## Side "a" is the player's side.
func open_local(slot: int, d: Dictionary) -> Dictionary:
	if is_active():
		return {"ok": false, "reason": "busy"}
	var enc := _bind()
	if enc == null or _session() == null:
		return {"ok": false, "reason": "no_field"}
	_seq += 1
	var lp := _leader_pos(slot)
	var field := pick_field(lp) if not (d.get("center") is Vector3) else [d.center, (d.get("dir", Vector3.FORWARD) as Vector3)]
	var center: Vector3 = field[0]
	var dir: Vector3 = field[1]
	var names: Array = d.get("names", ["the town", "the enemy"])
	var n: Array = (d.get("n", [4, 4]) as Array).duplicate()
	n[0] = slice_bonus(slot, int(n[0]), int(n[0]) + 4)   # cloud SK: tactics.slice_add (an assault's militia or company)
	var realms: Array = d.get("realms", [0, 0])
	battle = {"seq": _seq, "slot": slot, "ours": 0, "theirs": 0, "why": String(d.get("why", "local")), "local": true,
		"our_realm": int(realms[0]), "their_realm": int(realms[1]), "troops": [int(n[0]), int(n[1])], "morale": [1.0, 1.0],
		"n": [int(n[0]), int(n[1])], "center": center, "dir": dir, "t0": sim_time, "realm_names": [String(names[0]), String(names[1])],
		"leaders": d.get("leaders", ["", ""]), "routed": "", "closed": false, "player_kills": 0, "band_kills": 0, "soldier_kills": 0,
		"deeds": [], "levy": [], "ch_id": (_session().chronicle as Object).get_instance_id() if _session().chronicle != null else 0,
		"tick0": int(_session().chronicle.call(&"get_tick")) if _session().chronicle != null else 0, "on_battle_over": d.get("on_battle_over", Callable()),
		"rout_at": [rout_loss_for(slot, 0), rout_loss_for(slot, 1)], "dress_b": enemy_dress_of(_session(), slot)}
	soldiers.clear()
	_slot_of_row.clear()
	var cult_b := _culture_for(int(realms[1]))
	for side_i in 2:
		for k in int(n[side_i]):
			var sid := "%s%d_%s_%02d" % [ID_PREFIX, _seq, "a" if side_i == 0 else "b", k]
			_spawn(enc, sid, side_i, k, _line_spot(center, dir, side_i, k, int(n[side_i])), dir, [], cult_b)
	battle["open_text"] = String(d.get("open_text", ""))
	_caption(String(battle.open_text))
	return {"ok": true, "n": battle.n.duplicate(), "center": center, "text": battle.open_text}


## An open place for the field near `lp`: [center, dir from the player to the field].
func pick_field(lp: Vector3) -> Array:
	var w: Variant = host.get(&"world") if host != null else null
	var marks: Array = []
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"get_landmarks"):
		for v: Variant in ((w as Object).call(&"get_landmarks") as Dictionary).values():
			if v is Vector3:
				marks.append(v)
			elif v is Dictionary and (v as Dictionary).get("pos") is Vector3:
				marks.append((v as Dictionary)["pos"])
	var best := lp + Vector3(0.0, 0.0, 28.0)
	var best_s := INF
	for r: float in [28.0, 36.0, 22.0]:
		for i in 12:
			var ang := float(i) / 12.0 * TAU
			var c := lp + Vector3(sin(ang), 0.0, cos(ang)) * r
			var score := r * 0.05
			if w != null and is_instance_valid(w):
				var o := w as Object
				if o.has_method(&"is_walkable") and not bool(o.call(&"is_walkable", Vector3(c.x, float(o.call(&"ground_y_at", c.x, c.z)), c.z))):
					continue
				if o.has_method(&"river_edge_at") and float(o.call(&"river_edge_at", c.x, c.z)) < 8.0:
					continue
				if o.has_method(&"height_range_at"):
					var hr: Vector2 = o.call(&"height_range_at", c.x, c.z, 9.0, 9.0)
					score += (hr.y - hr.x) * 2.0
			for mk: Vector3 in marks:
				var d := Vector2(mk.x - c.x, mk.z - c.z).length()
				if d < 26.0:
					score += (26.0 - d) * 0.6
			if score < best_s:
				best_s = score
				best = c
	best.y = _ground(best.x, best.z, lp.y)
	var dir := Vector3(best.x - lp.x, 0.0, best.z - lp.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	return [best, dir]


func _line_spot(center: Vector3, dir: Vector3, side_i: int, k: int, n: int) -> Array:
	var right := Vector3(dir.z, 0.0, -dir.x)
	var rank := k / PER_RANK
	var in_rank := mini(PER_RANK, n - rank * PER_RANK)
	var file := k % PER_RANK
	var lat := (float(file) - float(in_rank - 1) * 0.5) * FILE_M
	var sgn := -1.0 if side_i == 0 else 1.0
	var p := center + dir * sgn * (LINE_GAP_M * 0.5 + float(rank) * 1.8) + right * lat
	p.y = _ground(p.x, p.z, center.y)
	var face := dir * -sgn
	return [p, atan2(face.x, face.z)]


func _culture_for(realm_id: int) -> StringName:
	var c := CultureDress.resolve_id(realm_id)
	return c if c != &"hearthfolk" else CultureDress.resolve_id(realm_id + 1)


func _spawn(enc: ValleyCombatEncounters, sid: String, side_i: int, k: int, spot: Array, dir: Vector3, levy: Array, cult_b: StringName) -> void:
	var heavy := (k % 4) == 3
	var brain_id := "bandit_cleaver" if heavy else "bandit_skirmisher"
	var base := EncounterTuning.fighter({"id": brain_id, "hp": 105.0 if heavy else 75.0, "poise": 52.0 if heavy else 30.0,
		"attack_damage": 26.0 if heavy else 15.0, "attack_poise": 34.0 if heavy else 14.0, "windup_sec": 0.72 if heavy else 0.44,
		"active_sec": 0.18 if heavy else 0.15, "recover_sec": 0.95 if heavy else 0.48, "move_speed": 2.6 if heavy else 3.1})
	var realm_name := String(battle.realm_names[side_i])
	var nm := String(levy[1]) if not levy.is_empty() else "%s %s" % [realm_name, "axeman" if heavy else "footman"]
	var seed_i := int(battle.seq) * 1000 + side_i * 100 + k + int(battle.ours if side_i == 0 else battle.theirs) % 997
	var spec := {
		"id": sid, "display_name": nm, "kind": "soldier", "faction": "realm_%d" % int(battle.our_realm if side_i == 0 else battle.their_realm),
		"role": &"guard", "gear_kit": &"watch" if side_i == 0 else &"sergeant",
		"archetype": "great_dane_axe" if heavy else "falchion", "material_tier": "iron",
		"shield_kind": "" if heavy else ("buckler" if side_i == 0 else "heater"),
		"armor_type": "mail" if heavy else "leather", "armor_dr": 0.22 if heavy else 0.14, "impact_material": "metal" if heavy else "flesh",
		"hp": float(base.get("hp", 75.0)), "poise": float(base.get("poise", 30.0)),
		"attack_damage": float(base.get("attack_damage", 15.0)), "attack_poise": float(base.get("attack_poise", 14.0)),
		"windup_sec": float(base.get("windup_sec", 0.44)), "active_sec": float(base.get("active_sec", 0.15)),
		"recover_sec": float(base.get("recover_sec", 0.48)), "guard_break": heavy, "move_speed": float(base.get("move_speed", 3.0)),
		"hostile": side_i == 1, "pos": spot[0], "patrol_points": [spot[0]], "person_seed": seed_i, "loot_index": 0,
		"with_trail": false, "side": "a" if side_i == 0 else "b", "friendly": side_i == 0, "brain_id": brain_id,
		"realm": int(battle.our_realm if side_i == 0 else battle.their_realm),
	}
	if side_i == 1:
		spec["culture"] = cult_b
	var f := enc.spawn_battle_fighter(spec)
	if f.is_empty():
		return
	f["yaw"] = float(spot[1])
	f["aggro"] = false                             # dressing the line: the advance comes at DRESS_S
	f["state"] = "idle"
	f["home_pos"] = (spot[0] as Vector3) + dir * (FLEE_M if side_i == 1 else -FLEE_M)   # the rear: where a broken line runs
	var rs := ROW_SLOT_BASE + int(battle.seq) % 100 * 100 + side_i * 50 + k
	f["row_slot"] = rs
	_slot_of_row[rs] = sid
	var actor := f.get("actor") as EncounterActor
	if actor != null:
		actor.place(spot[0], float(spot[1]))
		actor.set_meta(&"battle_soldier", sid)
	soldiers[sid] = {"side": side_i, "name": nm, "levy_key": String(levy[0]) if not levy.is_empty() else "",
		"person": 0, "dead": false, "fled": false, "killer": ""}


# ------------------------------------------------------------------ the field

## ValleyCombatEncounters.battle_rows_fn: the rows soldier `f` fights.
func rows_for(f: Dictionary, rows: Array) -> Array:
	var enc := _enc()
	var t := enc.sim_time if enc != null else sim_time
	if t != _rows_t:
		_rows_t = t
		_rows_a.clear()
		_rows_b.clear()
		if enc != null:
			for sid: String in soldiers:
				var g: Dictionary = enc._targets_by_id.get(sid, {})
				if g.is_empty() or not bool(g.get("alive", false)) or String(g.get("state", "")) == "flee":
					continue
				var a := g.get("actor") as EncounterActor
				if a == null or not is_instance_valid(a):
					continue
				var row := {"slot": int(g.get("row_slot", 0)), "actor": a, "pos": g["pos"], "sprinting": false, "gait": "",
					"untouchable": false, "down": false, "proxy": false, "fighter_id": sid}
				(_rows_a if String(g.get("side", "")) == "a" else _rows_b).append(row)
	if String(f.get("side", "")) == "a":
		return _rows_b
	var out: Array = []
	for r: Dictionary in rows:
		if not bool(r.get("proxy", false)):
			out.append(r)
	return out + _rows_a


func _tick_field(dt: float) -> void:
	var enc := _bind()
	if enc == null:
		return
	var b := battle
	# cloud SK: tactics.ambush_s: the enemy line (side b) stands dressing longer after the player's goes (dress_b).
	for si in 2:
		var flag := "advanced" if si == 0 else "advanced_b"
		if bool(b.get(flag, false)) or sim_time - float(b.t0) < (DRESS_S if si == 0 else float(b.get("dress_b", DRESS_S))):
			continue
		b[flag] = true
		for sid: String in soldiers:
			if int(soldiers[sid].side) != si:
				continue
			var g: Dictionary = enc._targets_by_id.get(sid, {})
			if not g.is_empty() and bool(g.get("alive", false)):
				g["aggro"] = true
				g["state"] = "chase"
		if si == 0:
			_caption("The lines advance.")
	if bool(b.closed):
		b["clear_t"] = float(b.get("clear_t", 0.0)) + dt
		if float(b.clear_t) >= CORPSE_CLEAR_S:
			clear_field()
		return
	if String(b.get("line", "")) == "hold" and String(b.routed) == "":
		_stand_line(false)                         # cloud SK act: tactics.act_line
	var lost := [0, 0]
	var left := [0, 0]
	var center: Vector3 = b.center
	for sid: String in soldiers.keys():
		var rec: Dictionary = soldiers[sid]
		var si := int(rec.side)
		if bool(rec.dead) or bool(rec.fled):
			lost[si] += 1
			continue
		var f: Dictionary = enc._targets_by_id.get(sid, {})
		if f.is_empty():
			rec["fled"] = true
			lost[si] += 1
			continue
		if not bool(f.get("alive", false)):
			rec["dead"] = true
			lost[si] += 1
			continue
		var st := String(f.get("state", ""))
		if st == "flee":
			var pos: Vector3 = f["pos"]
			if Vector2(pos.x - center.x, pos.z - center.z).length() >= FLEE_M * 0.8 or _flat(pos, f["home_pos"]) <= 3.0:
				rec["fled"] = true
				lost[si] += 1
				enc.remove_battle_fighter(sid)
			continue
		left[si] += 1
		# A soldier's blow on a soldier: by rule on the first ACTIVE frame of his swing.
		if st == "active":
			if not bool(f.get("battle_struck", false)):
				f["battle_struck"] = true
				_soldier_blow(enc, f)
		else:
			f["battle_struck"] = false
	b["lost"] = lost
	b["left"] = left
	# Rout: half a side down breaks the rest.
	for si in 2:
		var rl := float((b.get("rout_at", [ROUT_LOSS, ROUT_LOSS]) as Array)[si])   # cloud SK: tactics.hold_add / break_add
		if String(b.routed) == "" and int(b.n[si]) > 0 and float(lost[si]) / float(b.n[si]) >= rl and left[si] > 0:
			_rout(enc, si)
	var lp := _leader_pos(int(b.slot))
	if left[0] == 0 or left[1] == 0:
		var outcome := RealmBattle.OUT_OURS if left[1] == 0 and left[0] > 0 else (RealmBattle.OUT_THEIRS if left[0] == 0 and left[1] > 0 else RealmBattle.OUT_UNDECIDED)
		close_battle(outcome)
	elif _flat(lp, center) > RealmKnobs.f(_session(), RealmKnobs.BATTLE_LEAVE_M):
		close_battle(RealmBattle.OUT_UNDECIDED)


## cloud SK act (tactics.act_line): the leader's shout to the whole line of his side in a battle: "hold" stands it where
## it is (a man fights only what comes within LINE_REACH_M of him), "charge" sends it in at once, dressed or not. One order
## in LINE_AGAIN_S; a line that has broken hears nobody. True when the line took the order.
const LINE_REACH_M := 5.0
const LINE_AGAIN_S := 6.0

func line_order(slot: int, order: String) -> bool:
	if not is_active() or int(battle.get("slot", -1)) != slot or not (order in ["hold", "charge"]) or not SkActs.has_act(_session(), slot, "tactics.act_line"):
		return false
	if String(battle.routed) == "a" or sim_time - float(battle.get("line_at", -100.0)) < LINE_AGAIN_S:
		return false
	battle["line_at"] = sim_time
	battle["line"] = order
	battle["advanced"] = true
	_stand_line(order == "charge")
	_caption(SkActs.words(_session(), "act.tactics.line." + order))
	return true


## The player's side under its order: `go` sends every man in; else each stands until a foe is on him.
func _stand_line(go: bool) -> void:
	var enc := _enc()
	if enc == null:
		return
	for sid: String in soldiers:
		var rec: Dictionary = soldiers[sid]
		if int(rec.side) != 0 or bool(rec.dead) or bool(rec.fled):
			continue
		var f: Dictionary = enc._targets_by_id.get(sid, {})
		if f.is_empty() or not bool(f.get("alive", false)) or not (String(f.get("state", "")) in ["idle", "chase"]):
			continue
		var near := go
		for oid: String in soldiers:
			if near:
				break
			var o: Dictionary = enc._targets_by_id.get(oid, {})
			near = int(soldiers[oid].side) == 1 and not o.is_empty() and bool(o.get("alive", false)) and _flat(o["pos"], f["pos"]) <= LINE_REACH_M
		if near != bool(f.get("aggro", false)) or (near and String(f["state"]) == "idle"):
			f["aggro"] = near
			f["state"] = "chase" if near else "idle"
			enc._release_tokens(sid)


func _soldier_blow(enc: ValleyCombatEncounters, f: Dictionary) -> void:
	var tid := String(_slot_of_row.get(int(f.get("target_slot", -1)), ""))
	if tid == "":
		return                                     # his target is the player or a band member: the swept blow did it
	var yaw := float(f.get("yaw", 0.0))
	enc.apply_ally_melee_hit(tid, {"damage": float(f.get("attack_damage", 15.0)), "armor_pierce": 0.15,
		"poise_damage": float(f.get("attack_poise", 14.0)), "guard_break": bool(f.get("guard_break", false)),
		"heavy": bool(f.get("attack_heavy", false)), "from": f["pos"], "dir": Vector3(sin(yaw), 0.0, cos(yaw)),
		"reach_m": float(f.get("reach_m", 1.3)) + 0.55, "arc_deg": 130.0, "row_slot": int(f.get("row_slot", -1)),
		"side": String(f.get("side", "")), "credit": {"slot": -1, "soldier": String(f["id"]), "side": String(f.get("side", ""))}})


func _rout(enc: ValleyCombatEncounters, si: int) -> void:
	battle["routed"] = "a" if si == 0 else "b"
	for sid: String in soldiers:
		var rec: Dictionary = soldiers[sid]
		if int(rec.side) != si or bool(rec.dead) or bool(rec.fled):
			continue
		var f: Dictionary = enc._targets_by_id.get(sid, {})
		if f.is_empty() or not bool(f.get("alive", false)):
			continue
		enc._release_tokens(sid)
		f["state"] = "flee"
		f["state_t"] = 0.0
		f["aggro"] = false
		f["blocking"] = false
	_caption("The line of %s breaks and runs!" % String(battle.realm_names[si]))


# ------------------------------------------------------------------ kills and deeds

func _on_player_hit(hit: Dictionary) -> void:
	if not is_active() or String(hit.get("target_kind", "")) != "soldier" or not bool(hit.get("defeated", false)):
		return
	var tid := String(hit.get("target_id", ""))
	if not soldiers.has(tid):
		return
	soldiers[tid]["killer"] = "p:%d" % int(battle.slot)
	battle["player_kills"] = int(battle.player_kills) + 1
	var s := _session()
	var dl: Object = s.get(&"deeds") as Object if s != null else null
	if dl == null:
		return
	var pres: Variant = host.call(&"_deeds_presenter") if host != null and host.has_method(&"_deeds_presenter") else null
	var obs: Array = (pres as Object).call(&"observers") if pres != null else []
	var rec: Dictionary = dl.call(&"record", int(battle.slot), &"Kill", {"victim": soldier_person(tid),
		"pos": hit.get("spark_pos", Vector3.ZERO), "observers": obs, "magnitude": 0.8, "subkind": "soldier",
		"flags": E.DF_SELF_DEFENCE})
	(battle.deeds as Array).append({"who": "player", "target": tid, "deed": int(rec.get("event", 0)), "agent": int(rec.get("agent", 0))})
	var st: Object = dl.get(&"store") as Object
	var victim := int(rec.get("victim", 0))
	if st != null and victim != 0 and (st.get(&"persons") as Dictionary).has(victim):
		var p: Dictionary = (st.get(&"persons") as Dictionary)[victim]
		p["flags"] = int(p.flags) & ~E.P_ALIVE
		p["death_tick"] = int(st.get(&"tick"))


func _on_ally_hit(hit: Dictionary) -> void:
	if not is_active() or not bool(hit.get("defeated", false)):
		return
	var tid := String(hit.get("target_id", ""))
	if not soldiers.has(tid):
		return
	var cr: Dictionary = hit.get("credit", {})
	if cr.has("soldier"):
		soldiers[tid]["killer"] = "s:" + String(cr.soldier)
		battle["soldier_kills"] = int(battle.soldier_kills) + 1
	else:
		soldiers[tid]["killer"] = "m:%d:%s" % [int(cr.get("slot", -1)), String(cr.get("member", ""))]
		battle["band_kills"] = int(battle.band_kills) + 1   # its Kill deed is the war band's (ValleyWarBand._record_kill)


## The soldier's Person in Belorgard's store (made on first need): a levied resident is himself.
func soldier_person(tid: String) -> int:
	var rec: Dictionary = soldiers.get(tid, {})
	var s := _session()
	var dl: Object = s.get(&"deeds") as Object if s != null else null
	if rec.is_empty() or dl == null:
		return 0
	if int(rec.person) != 0:
		return int(rec.person)
	var st: Object = dl.call(&"ensure")
	if st == null:
		return 0
	var key := StringName(String(rec.levy_key)) if String(rec.levy_key) != "" else StringName("battle:%s" % tid)
	var pid := int(st.call(&"person_by_key", key))
	if pid == 0:
		var nm := String(rec.name)
		pid = int(st.call(&"add_person", {"name": nm, "first": nm.split(" ")[0], "sex": "m", "role": "role.guard",
			"traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": 2, "key": key, "location": int(st.get(&"venue")),
			"flags": E.P_ALIVE | E.P_PERMANENT}))
	rec["person"] = pid
	return pid


# ------------------------------------------------------------------ closing: the slice back into the Chronicle

func close_battle(outcome: int) -> Dictionary:
	if not is_active():
		return {"ok": false, "reason": "no_battle"}
	var b := battle
	var lost := [0, 0]
	for sid: String in soldiers:
		var rec: Dictionary = soldiers[sid]
		if bool(rec.dead) or bool(rec.fled):
			lost[int(rec.side)] += 1
	b["lost"] = lost
	if bool(b.get("local", false)):
		return _close_local(outcome, lost)
	var rb := realm_battle()
	# The player's reach is bounded by his standing (WarTip): his and his band's kills beyond the cap do not count.
	var by_player := 0
	for sid: String in soldiers:
		var kr := String(soldiers[sid].get("killer", ""))
		if int(soldiers[sid].side) == 1 and (kr.begins_with("p:") or kr.begins_with("m:")):
			by_player += 1
	var tip := WarTip.bound(_session(), rb.person_of(int(b.slot)), int(b.n[1]), lost[1], by_player, outcome, ROUT_LOSS)
	b["tip"] = tip
	outcome = int(tip.outcome)
	b["lost_sent"] = lost_sent(int(b.slot), int(lost[0]))   # cloud SK: tactics.spared_frac
	var res := rb.close(int(b.slot), int(b.ours), int(b.theirs), outcome, int(b.n[0]), int(b.lost_sent), int(b.n[1]), int(tip.lost_theirs))
	b["closed"] = true
	b["outcome"] = outcome
	b["result"] = res
	var enc := _enc()
	if enc != null:
		for sid: String in soldiers:
			var f: Dictionary = enc._targets_by_id.get(sid, {})
			if not f.is_empty() and bool(f.get("alive", false)):
				enc._release_tokens(sid)
				f["aggro"] = false
				f["state"] = "idle"
	# The news, in the Chronicle's numbers.
	var after: Dictionary = res.get("after", {})
	var vars := _vars()
	vars["lost"] = lost[0]
	vars["their_lost"] = lost[1]
	vars["after"] = RealmWatch._num(int((after.get("ours", {}) as Dictionary).get("troops", 0)))
	vars["enemy_after"] = RealmWatch._num(int((after.get("theirs", {}) as Dictionary).get("troops", 0)))
	var tpl: String = ["battle_won", "battle_lost", "battle_undecided", "battle_undecided"][clampi(outcome, 0, 3)]
	var s := _session()
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch if s != null else null
	var sid_v := int(s.active_settlement_id) if s != null else 0
	var fell: Array = []
	var stood: Array = []
	for pair: Array in b.levy:
		var key := String(pair[0])
		var dead := false
		for tid: String in soldiers:
			if String(soldiers[tid].levy_key) == key and bool(soldiers[tid].dead):
				dead = true
		if dead:
			fell.append(String(pair[1]))
			if rw != null:
				rw.levy_fell_in_battle(int(b.ours), key, String(pair[1]), vars)
		else:
			stood.append(String(pair[1]))
	b["levy_fell"] = fell
	b["levy_stood"] = stood
	var text := ""
	if rw != null:
		text = rw.battle_notice("battle_end|%d|%d|%d" % [int(b.ours), int(b.theirs), int(b.seq)], "battle_end", tpl, vars,
			int(b.our_realm), sid_v, 0.85, {"outcome": RealmBattle.OUTCOME_NAMES[outcome], "lost": lost.duplicate(), "n": b.n.duplicate(),
			"before": (res.get("before", {}) as Dictionary).duplicate(true), "after": after.duplicate(true), "fell": fell.duplicate()})
		if not fell.is_empty():
			text += " " + RealmWatch.fill(rw.words("line", "battle_levy_fell"), {"names": RealmWatch._join(fell), "valley": vars.valley})
		if not stood.is_empty():
			text += " " + RealmWatch.fill(rw.words("line", "battle_levy_stood"), {"names": RealmWatch._join(stood), "valley": vars.valley})
	if bool(tip.get("capped", false)):
		text += " " + String(WarTip.doc().get("line_capped", ""))
	elif int(tip.get("by_player", 0)) > 0:
		text += " " + String(WarTip.doc().get("line_counted", ""))
	b["close_text"] = text
	_caption(text)
	history.append({"seq": int(b.seq), "ours": int(b.ours), "theirs": int(b.theirs), "outcome": RealmBattle.OUTCOME_NAMES[outcome],
		"n": b.n.duplicate(), "lost": lost.duplicate(), "player_kills": int(b.player_kills), "band_kills": int(b.band_kills),
		"tip": tip.duplicate(),
		"text": text, "ok": bool(res.get("ok", false))})
	return res


func _close_local(outcome: int, lost: Array) -> Dictionary:
	var b := battle
	b["closed"] = true
	b["outcome"] = outcome
	var enc := _enc()
	if enc != null:
		for sid: String in soldiers:
			var f: Dictionary = enc._targets_by_id.get(sid, {})
			if not f.is_empty() and bool(f.get("alive", false)):
				enc._release_tokens(sid)
				f["aggro"] = false
				f["state"] = "idle"
	var cb: Callable = b.get("on_battle_over", Callable())
	var text := ""
	if cb.is_valid():
		text = String(cb.call(outcome, lost.duplicate(), b))
	b["close_text"] = text
	_caption(text)
	history.append({"seq": int(b.seq), "local": true, "why": String(b.why), "outcome": RealmBattle.OUTCOME_NAMES[outcome], "n": b.n.duplicate(),
		"lost": lost.duplicate(), "player_kills": int(b.player_kills), "band_kills": int(b.band_kills), "text": text, "ok": true})
	return {"ok": true, "outcome": outcome, "local": true}


## True when the session's Chronicle is no longer the one the battle was opened in (a load), or went back in time.
func _reloaded() -> bool:
	var s := _session()
	if s == null or s.get(&"chronicle") == null:
		return true
	var ch: Object = s.chronicle
	return ch.get_instance_id() != int(battle.get("ch_id", 0)) or int(ch.call(&"get_tick")) < int(battle.get("tick0", 0))


## A load under a battle on the field (SAVE in the class notes): the slice is not restored. The bodies go; the
## Chronicle's hold on the two hosts (in the loaded save) is released untouched (OUT_ABANDONED). Returns the pairs released.
func abandon_on_load() -> int:
	var was := battle.duplicate()
	clear_field()
	history.append({"seq": int(was.get("seq", 0)), "ours": int(was.get("ours", 0)), "theirs": int(was.get("theirs", 0)),
		"outcome": "abandoned_by_load", "n": was.get("n", [0, 0]), "lost": was.get("lost", [0, 0]), "ok": true, "text": ""})
	var rb := realm_battle()
	return rb.release_orphans(local_slot()) if rb != null else 0


## A shout of someone who has no men of his own but stands in side "a"'s line (cloud U, QA 2026-12-23): the charge
## carries down it, and the line goes now; for the rest it keeps to its captains.
func line_shout(order: String) -> Dictionary:
	if order == "charge" and not bool(battle.get("advanced", false)):
		battle["t0"] = sim_time - DRESS_S
		return {"ok": true, "line": "The line takes up the shout and goes."}
	return {"ok": order == "charge", "line": "They are already in it." if order == "charge" else "The line keeps to its own captains; only a charge carries down it."}


## Takes every soldier off the field (the corpses' time is up, or a test).
func clear_field() -> void:
	var enc := _enc()
	if enc != null:
		for sid: String in soldiers:
			enc.remove_battle_fighter(sid)
	soldiers.clear()
	_slot_of_row.clear()
	_rows_a.clear()
	_rows_b.clear()
	battle = {}


func _vars() -> Dictionary:
	var b := battle
	var s := _session()
	return {"realm": String(b.realm_names[0]), "enemy": String(b.realm_names[1]), "leader": String(b.leaders[0]),
		"enemy_leader": String(b.leaders[1]), "troops": RealmWatch._num(int(b.troops[0])), "enemy_troops": RealmWatch._num(int(b.troops[1])),
		"n": int(b.n[0]), "m": int(b.n[1]), "valley": String(s.call(&"settlement_name", int(s.active_settlement_id))) if s != null else "the valley"}


## P3: the field's numbers for a HUD line or a test.
func status_text() -> String:
	if battle.is_empty():
		return ""
	var b := battle
	var lost: Array = b.get("lost", [0, 0])
	return "Slice of %s vs %s: %d vs %d here. Down or fled: %d / %d%s" % [RealmWatch._num(int(b.troops[0])),
		RealmWatch._num(int(b.troops[1])), int(b.n[0]), int(b.n[1]), int(lost[0]), int(lost[1]),
		(" - %s routed" % String(b.realm_names[0 if String(b.routed) == "a" else 1])) if String(b.routed) != "" else ""]


func _caption(text: String) -> void:
	if text == "" or host == null:
		return
	var cs: Variant = host.get(&"caption_strip")
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", &"battle", text, SoundBank.BUS_VOICE, "", false)


func _ground(x: float, z: float, fallback: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return fallback


func _in_dungeon() -> bool:
	if host == null:
		return false
	var v: Variant = host.get(&"_in_dungeon")
	return v is bool and bool(v)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
