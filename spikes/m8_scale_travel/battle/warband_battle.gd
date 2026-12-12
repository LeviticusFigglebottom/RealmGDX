class_name WarbandBattle
extends RefCounted
## M8 Track 1 — Instanced War Band Battles Around the Player (3 Tactical Orders + Fall Back).
##
## Player commands a war band (12-24 allied fighters) vs enemy host/bandits/braced spearmen using
## 3 core Tactical Orders (`HOLD`, `CHARGE`, `FLANK`, plus `FALL_BACK` safety):
##   - Affects 2D/3D formation geometry, morale, anti-charge bracing, flank multipliers, and casualties.
##   - Deterministically proves on identical seed & forces that tactical `FLANK` and `HOLD` beat blind
##     frontal `CHARGE` into braced spears and break enemy morale cleanly!
##   - Strictly `owner_slot`-keyed (`MULTIPLAYER_READY.md`, ZERO player singletons, ZERO global RNG).

const _Rng = preload("res://core/m8_rng.gd")

const VALID_ORDERS := ["HOLD", "CHARGE", "FLANK", "FALL_BACK"]
const VALID_ENEMY_STANCES := ["braced_spears", "skirmish_raiders", "shieldwall"]

const ORDER_PROFILES := {
	"HOLD": {
		"label": "Hold Shieldwall",
		"offense_mult": 0.96,
		"defense_mult": 1.62,
		"flank_mult": 1.00,
		"morale_shock_mult": 1.10,
		"morale_resist_mult": 1.48,
		"enemy_brace_trigger": 0.65, # Holding does not impale itself on enemy spears
		"formation": "shieldwall",
	},
	"CHARGE": {
		"label": "Frontal Wedge Charge",
		"offense_mult": 1.32,
		"defense_mult": 0.64,
		"flank_mult": 1.00,
		"morale_shock_mult": 1.25,
		"morale_resist_mult": 0.72,
		"enemy_brace_trigger": 2.05, # Charging headlong into braced spears suffers severe counter-brace!
		"formation": "wedge",
	},
	"FLANK": {
		"label": "Double-Envelopment Flank",
		"offense_mult": 1.22,
		"defense_mult": 1.32,
		"flank_mult": 1.78,
		"morale_shock_mult": 1.95,
		"morale_resist_mult": 1.30,
		"enemy_brace_trigger": 0.48, # Envelopment bypasses frontal spear wall completely!
		"formation": "pincer",
	},
	"FALL_BACK": {
		"label": "Ordered Fighting Withdrawal",
		"offense_mult": 0.42,
		"defense_mult": 1.55,
		"flank_mult": 1.00,
		"morale_shock_mult": 0.45,
		"morale_resist_mult": 1.25,
		"enemy_brace_trigger": 0.40,
		"formation": "retreat_screen",
	},
}

var world_seed: int = 1
var battles: Dictionary = {} # int battle_id -> Dictionary
var next_battle_id: int = 30001


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val


func create_battle(
	owner_slot: int,
	settlement_id: int,
	ally_count: int = 18,
	enemy_count: int = 18,
	enemy_stance: String = "braced_spears",
	battle_seed_override: int = -1
) -> Dictionary:
	if owner_slot < 0:
		return {"ok": false, "error": "owner_slot must be >= 0"}
	if ally_count < 1 or ally_count > 32:
		return {"ok": false, "error": "ally_count must be in [1, 32]"}
	if enemy_count < 1 or enemy_count > 32:
		return {"ok": false, "error": "enemy_count must be in [1, 32]"}
	if not (enemy_stance in VALID_ENEMY_STANCES):
		return {"ok": false, "error": "invalid enemy_stance: %s" % enemy_stance}

	var bid := next_battle_id
	next_battle_id += 1
	var bseed := world_seed if battle_seed_override < 0 else battle_seed_override

	var allies: Array[Dictionary] = []
	for i in ally_count:
		var role := "shield" if (i % 3 == 0) else ("blade" if (i % 3 == 1) else "skirmisher")
		allies.append({
			"idx": i,
			"role": role,
			"hp": 100.0,
			"max_hp": 100.0,
			"alive": true,
			"x": 0.0,
			"z": -9.0,
		})

	var enemies: Array[Dictionary] = []
	for i in enemy_count:
		var erole := "spear" if enemy_stance == "braced_spears" else ("shield" if enemy_stance == "shieldwall" else "raider")
		enemies.append({
			"idx": i,
			"role": erole,
			"hp": 100.0,
			"max_hp": 100.0,
			"alive": true,
			"x": 0.0,
			"z": 7.0,
		})

	var b := {
		"id": bid,
		"owner_slot": owner_slot,
		"settlement_id": settlement_id,
		"battle_seed": bseed,
		"enemy_stance": enemy_stance,
		"current_order": "HOLD",
		"status": "active",
		"outcome": "ongoing",
		"round": 0,
		"ally_start": ally_count,
		"enemy_start": enemy_count,
		"ally_morale": 100.0,
		"enemy_morale": 100.0,
		"flank_mult_applied": 1.0,
		"allies": allies,
		"enemies": enemies,
		"round_log": [],
	}
	_layout_formations(b, "HOLD", 0)
	battles[bid] = b
	return {"ok": true, "battle_id": bid, "battle": _public_summary(b)}


func get_battle(battle_id: int) -> Dictionary:
	if not battles.has(battle_id):
		return {"ok": false, "error": "unknown battle_id: %d" % battle_id}
	var s := _public_summary(battles[battle_id] as Dictionary)
	s["ok"] = true
	return s


func issue_order(owner_slot: int, battle_id: int, order: String) -> Dictionary:
	if owner_slot < 0:
		return {"ok": false, "error": "owner_slot must be >= 0"}
	if not battles.has(battle_id):
		return {"ok": false, "error": "unknown battle_id: %d" % battle_id}
	if not (order in VALID_ORDERS):
		return {"ok": false, "error": "invalid warband order: %s (expected HOLD, CHARGE, FLANK, FALL_BACK)" % order}

	var b: Dictionary = battles[battle_id]
	if int(b["owner_slot"]) != owner_slot:
		return {"ok": false, "error": "slot %d does not command battle %d (owned by slot %d)" % [owner_slot, battle_id, int(b["owner_slot"])]}
	if String(b["status"]) != "active":
		return {"ok": false, "error": "battle %d is already concluded (%s)" % [battle_id, String(b["outcome"])]}
	if _count_alive(b["allies"] as Array) <= 0:
		return {"ok": false, "error": "cannot issue order to dead/empty warband"}

	b["current_order"] = order
	_layout_formations(b, order, int(b["round"]))
	return {"ok": true, "battle_id": battle_id, "order": order, "formation": String((ORDER_PROFILES[order] as Dictionary)["formation"])}


func step_round(owner_slot: int, battle_id: int) -> Dictionary:
	if not battles.has(battle_id):
		return {"ok": false, "error": "unknown battle_id: %d" % battle_id}
	var b: Dictionary = battles[battle_id]
	if int(b["owner_slot"]) != owner_slot:
		return {"ok": false, "error": "slot %d does not command battle %d" % [owner_slot, battle_id]}
	if String(b["status"]) != "active":
		return {"ok": false, "error": "battle %d is not active" % battle_id}

	var allies: Array = b["allies"]
	var enemies: Array = b["enemies"]
	var a_alive := _count_alive(allies)
	var e_alive := _count_alive(enemies)
	if a_alive <= 0:
		b["status"] = "concluded"
		b["outcome"] = "defeat_annihilated"
		return {"ok": false, "error": "warband has no living fighters"}
	if e_alive <= 0:
		b["status"] = "concluded"
		b["outcome"] = "victory_annihilated"
		return {"ok": true, "battle": _public_summary(b)}

	var rnd := int(b["round"]) + 1
	b["round"] = rnd
	var order := String(b["current_order"])
	var prof: Dictionary = ORDER_PROFILES[order]
	var enemy_stance := String(b["enemy_stance"])
	var bseed := int(b["battle_seed"])
	var bid := int(b["id"])

	# Layout formation geometry for this round
	_layout_formations(b, order, rnd)

	# Compute tactical combat multipliers
	var ally_off := float(prof["offense_mult"]) * float(prof["flank_mult"])
	var ally_def := float(prof["defense_mult"])
	var brace_mult := float(prof["enemy_brace_trigger"]) if enemy_stance == "braced_spears" else 1.0
	if enemy_stance == "skirmish_raiders" and order == "CHARGE":
		ally_off *= 1.35 # Cavalry/wedge charge excels against unbraced skirmishers!
		brace_mult = 0.70

	b["flank_mult_applied"] = snappedf(float(prof["flank_mult"]), 0.01)

	# Allied strike against enemy host
	var ally_power := float(a_alive) * 20.5 * ally_off * (0.75 + 0.25 * (float(b["ally_morale"]) / 100.0))
	var enemy_power := float(e_alive) * 21.5 * brace_mult * (0.75 + 0.25 * (float(b["enemy_morale"]) / 100.0))

	# Distribute damage across living fighters deterministically (STREAM_POL_BATTLE 0x0606)
	var e_hits := _apply_squad_damage(enemies, ally_power / (1.05 if enemy_stance == "shieldwall" else 1.0), bseed, bid * 17 + 1, rnd)
	var a_hits := _apply_squad_damage(allies, enemy_power / maxf(0.4, ally_def), bseed, bid * 17 + 2, rnd)

	var a_after := _count_alive(allies)
	var e_after := _count_alive(enemies)
	var a_lost := a_alive - a_after
	var e_lost := e_alive - e_after

	# Morale shock calculation (flanking breaks braced spear morale decisively!)
	var e_morale_drop := (float(e_lost) * 8.5 + float(e_hits["dmg_total"]) * 0.024) * float(prof["morale_shock_mult"])
	var a_morale_drop := (float(a_lost) * 8.2 + float(a_hits["dmg_total"]) * 0.022) * (1.35 if (order == "CHARGE" and enemy_stance == "braced_spears") else 1.0) / maxf(0.5, float(prof["morale_resist_mult"]))

	b["enemy_morale"] = snappedf(clampf(float(b["enemy_morale"]) - e_morale_drop, 0.0, 100.0), 0.1)
	b["ally_morale"] = snappedf(clampf(float(b["ally_morale"]) - a_morale_drop, 0.0, 100.0), 0.1)

	(b["round_log"] as Array).append({
		"round": rnd,
		"order": order,
		"ally_alive": a_after,
		"enemy_alive": e_after,
		"ally_lost": a_lost,
		"enemy_lost": e_lost,
		"ally_morale": float(b["ally_morale"]),
		"enemy_morale": float(b["enemy_morale"]),
	})

	# Check battle conclusion conditions
	if order == "FALL_BACK" and rnd >= 2:
		b["status"] = "concluded"
		b["outcome"] = "withdrew_safely"
	elif e_after <= 0:
		b["status"] = "concluded"
		b["outcome"] = "victory_annihilated"
	elif a_after <= 0:
		b["status"] = "concluded"
		b["outcome"] = "defeat_annihilated"
	elif float(b["enemy_morale"]) <= 12.0 and float(b["ally_morale"]) > 18.0:
		b["status"] = "concluded"
		b["outcome"] = "victory_rout"
	elif float(b["ally_morale"]) <= 12.0:
		b["status"] = "concluded"
		b["outcome"] = "defeat_rout"

	return {"ok": true, "battle": _public_summary(b)}


func resolve_with_order(owner_slot: int, battle_id: int, order: String, max_rounds: int = 8) -> Dictionary:
	var ord_res := issue_order(owner_slot, battle_id, order)
	if not bool(ord_res["ok"]):
		return ord_res
	if max_rounds < 1 or max_rounds > 30:
		return {"ok": false, "error": "max_rounds must be in [1, 30]"}
	var b: Dictionary = battles[battle_id]
	for _r in max_rounds:
		if String(b["status"]) != "active":
			break
		var sr := step_round(owner_slot, battle_id)
		if not bool(sr["ok"]):
			return sr
	if String(b["status"]) == "active":
		var a_al := _count_alive(b["allies"] as Array)
		var e_al := _count_alive(b["enemies"] as Array)
		b["status"] = "concluded"
		if a_al > e_al or float(b["ally_morale"]) > float(b["enemy_morale"]) + 10.0:
			b["outcome"] = "victory_held"
		elif e_al > a_al:
			b["outcome"] = "defeat_overwhelmed"
		else:
			b["outcome"] = "stalemate"
	var res := _public_summary(b)
	res["ok"] = true
	return res


func _apply_squad_damage(squad: Array, total_dmg: float, bseed: int, entity_key: int, rnd: int) -> Dictionary:
	var living: Array[int] = []
	for i in squad.size():
		if bool((squad[i] as Dictionary)["alive"]):
			living.append(i)
	if living.is_empty() or total_dmg <= 0.0:
		return {"dmg_total": 0.0, "kills": 0}
	var strikes := mini(living.size(), maxi(2, int(round(float(living.size()) * 0.25))))
	var dmg_per_strike := (total_dmg * 1.35) / float(strikes)
	var applied := 0.0
	var kills := 0
	for k in strikes:
		# Weight toward front-line engaged fighters so skirmishes produce realistic casualties
		var front_pool := mini(living.size(), maxi(3, int(round(float(living.size()) * 0.55))))
		var pick := _Rng.draw_int_range(bseed, entity_key, _Rng.STREAM_POL_BATTLE, rnd * 100 + k, 0, 0, front_pool - 1)
		var idx := living[pick]
		var f: Dictionary = squad[idx]
		if not bool(f["alive"]):
			continue
		var jitter := 0.85 + _Rng.draw_float01(bseed, entity_key, _Rng.STREAM_POL_BATTLE, rnd * 100 + k, 1) * 0.30
		var hit := snappedf(dmg_per_strike * jitter, 0.1)
		f["hp"] = snappedf(maxf(0.0, float(f["hp"]) - hit), 0.1)
		applied += hit
		if float(f["hp"]) <= 0.0:
			f["alive"] = false
			kills += 1
	return {"dmg_total": snappedf(applied, 0.1), "kills": kills}


func _layout_formations(b: Dictionary, order: String, rnd: int) -> void:
	var allies: Array = b["allies"]
	var enemies: Array = b["enemies"]
	var na := allies.size()
	var ne := enemies.size()
	var t := clampf(float(rnd) / 4.0, 0.0, 1.0)

	# Enemy formation: braced spear line across center-top (z = +5..+8)
	for i in ne:
		var row := int(i / 9)
		var col := i % 9
		var cols_in_row := mini(9, ne - row * 9)
		var x := (float(col) - float(cols_in_row - 1) * 0.5) * 2.2
		var z := 5.5 + float(row) * 2.1
		(enemies[i] as Dictionary)["x"] = snappedf(x, 0.05)
		(enemies[i] as Dictionary)["z"] = snappedf(z, 0.05)

	# Allied formation geometry depends visibly on tactical order!
	for i in na:
		var x := 0.0
		var z := -7.5
		match order:
			"HOLD":
				# Tight 2-rank defensive shieldwall bracing center
				var row := int(i / 9)
				var col := i % 9
				var cols_in_row := mini(9, na - row * 9)
				x = (float(col) - float(cols_in_row - 1) * 0.5) * 1.85
				z = -5.5 - float(row) * 1.7 + t * 1.5
			"CHARGE":
				# Narrow frontal wedge rushing headlong into enemy spear center
				var rank := int(floor((-1.0 + sqrt(1.0 + 8.0 * float(i))) * 0.5))
				var pos_in_rank := i - int(rank * (rank + 1) / 2)
				x = (float(pos_in_rank) - float(rank) * 0.5) * 1.75
				z = (2.8 - float(rank) * 1.75) * t + (-6.0 - float(rank) * 1.6) * (1.0 - t)
			"FLANK":
				# Double-envelopment pincer: 4 center anvil shields + two flanking wings arcing around x=±14!
				if i < 4:
					x = (float(i) - 1.5) * 2.4
					z = -4.2 + t * 2.5
				else:
					var wi := i - 4
					var side := -1.0 if (wi % 2 == 0) else 1.0
					var k := int(wi / 2)
					var arc_ang := deg_to_rad(15.0 + float(k) * 14.0 + t * 38.0)
					x = side * (9.5 + cos(arc_ang) * 5.2)
					z = -2.5 + sin(arc_ang) * 9.5 + t * 2.2
			_:
				# FALL_BACK: wide dispersed withdrawal screen
				var row := int(i / 9)
				var col := i % 9
				var cols_in_row := mini(9, na - row * 9)
				x = (float(col) - float(cols_in_row - 1) * 0.5) * 2.7
				z = -11.0 - float(row) * 2.2 - t * 3.0
		(allies[i] as Dictionary)["x"] = snappedf(x, 0.05)
		(allies[i] as Dictionary)["z"] = snappedf(z, 0.05)


func _count_alive(squad: Array) -> int:
	var c := 0
	for f_v in squad:
		if bool((f_v as Dictionary)["alive"]):
			c += 1
	return c


func _public_summary(b: Dictionary) -> Dictionary:
	var a_alive := _count_alive(b["allies"] as Array)
	var e_alive := _count_alive(b["enemies"] as Array)
	var a_start := int(b["ally_start"])
	var e_start := int(b["enemy_start"])
	var summary := {
		"battle_id": int(b["id"]),
		"owner_slot": int(b["owner_slot"]),
		"settlement_id": int(b["settlement_id"]),
		"enemy_stance": String(b["enemy_stance"]),
		"order": String(b["current_order"]),
		"formation": String((ORDER_PROFILES[String(b["current_order"])] as Dictionary)["formation"]),
		"status": String(b["status"]),
		"outcome": String(b["outcome"]),
		"rounds_fought": int(b["round"]),
		"ally_start": a_start,
		"ally_alive": a_alive,
		"ally_casualties": a_start - a_alive,
		"enemy_start": e_start,
		"enemy_alive": e_alive,
		"enemy_casualties": e_start - e_alive,
		"ally_morale": float(b["ally_morale"]),
		"enemy_morale": float(b["enemy_morale"]),
		"flank_mult_applied": float(b["flank_mult_applied"]),
		"allies": (b["allies"] as Array).duplicate(true),
		"enemies": (b["enemies"] as Array).duplicate(true),
		"round_log": (b["round_log"] as Array).duplicate(true),
	}
	summary["battle_hash"] = _Rng.to_hex64(_Rng.hash_variant(summary))
	return summary


func slot_hash(owner_slot: int) -> String:
	var mine: Dictionary = {}
	for bid: int in _Rng.sorted_int_keys(battles):
		var b: Dictionary = battles[bid]
		if int(b["owner_slot"]) == owner_slot:
			mine[bid] = b
	return _Rng.to_hex64(_Rng.hash_variant(mine))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant({
		"world_seed": world_seed,
		"next_battle_id": next_battle_id,
		"battles": battles,
	}))


func to_dict() -> Dictionary:
	var b_out: Dictionary = {}
	for bid: int in _Rng.sorted_int_keys(battles):
		b_out[_Rng.to_hex64(bid)] = _Rng.encode_json_lossless(battles[bid])
	return {
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"next_battle_id": _Rng.encode_json_lossless(next_battle_id),
		"battles": b_out,
	}


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "battle snapshot must be Dictionary"}
	var d: Dictionary = raw
	for req: String in ["world_seed", "next_battle_id", "battles"]:
		if not d.has(req):
			return {"ok": false, "error": "battle snapshot missing key: %s" % req}
	var dec_seed := _Rng.decode_json_lossless(d["world_seed"])
	var dec_nb := _Rng.decode_json_lossless(d["next_battle_id"])
	if not bool(dec_seed["ok"]) or not bool(dec_nb["ok"]):
		return {"ok": false, "error": "corrupt header ints in battle snapshot"}
	if not (d["battles"] is Dictionary):
		return {"ok": false, "error": "battles must be Dictionary"}

	var new_battles: Dictionary = {}
	for hk_v in (d["battles"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["battles"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt battle row"}
		var bd: Dictionary = pv["value"]
		if int(bd.get("owner_slot", -1)) < 0:
			return {"ok": false, "error": "negative owner_slot in battle snapshot"}
		if not (String(bd.get("current_order", "")) in VALID_ORDERS):
			return {"ok": false, "error": "invalid order in battle snapshot"}
		new_battles[int(pk["value"])] = bd

	world_seed = int(dec_seed["value"])
	next_battle_id = int(dec_nb["value"])
	battles = new_battles
	return {"ok": true}
