class_name WarbandBattle
extends RefCounted
## M8 Scale & Travel — Instanced War Band Battles Around the Player (3 Tactical Orders + Fall Back).
##
## Player commands a war band (12-24 allied fighters) vs enemy host/bandits/braced spearmen using
## 3 core Tactical Orders (`HOLD`, `CHARGE`, `FLANK`, plus `FALL_BACK` safety).
##
## Integrated with:
##   - Canonical `RealmRng` (`STREAM_POL_BATTLE`) — ZERO raw RNG.
##   - `SaveGame` `WARB` world chunk (`to_save_dict()` / `from_save_dict()`, lossless `$i64`).
##   - Attached per-slot `NoticeFeed` (emits battle outcomes strictly to `owner_slot`).

const SCHEMA_VERSION := 1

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
		"enemy_brace_trigger": 0.65,
		"formation": "shieldwall",
	},
	"CHARGE": {
		"label": "Frontal Wedge Charge",
		"offense_mult": 1.32,
		"defense_mult": 0.64,
		"flank_mult": 1.00,
		"morale_shock_mult": 1.25,
		"morale_resist_mult": 0.72,
		"enemy_brace_trigger": 2.05,
		"formation": "wedge",
	},
	"FLANK": {
		"label": "Double-Envelopment Flank",
		"offense_mult": 1.22,
		"defense_mult": 1.32,
		"flank_mult": 1.78,
		"morale_shock_mult": 1.95,
		"morale_resist_mult": 1.30,
		"enemy_brace_trigger": 0.48,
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
var next_notice_seq: int = 1
var notice_feed: NoticeFeed = null


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val


func save_chunk_tag() -> String:
	return "WARB"


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed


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


func step_round(owner_slot: int, battle_id: int, sim_tick: int = 0) -> Dictionary:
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
		_emit_battle_outcome_notice(b, sim_tick)
		return {"ok": false, "error": "warband has no living fighters"}
	if e_alive <= 0:
		b["status"] = "concluded"
		b["outcome"] = "victory_annihilated"
		_emit_battle_outcome_notice(b, sim_tick)
		return {"ok": true, "battle": _public_summary(b)}

	var rnd := int(b["round"]) + 1
	b["round"] = rnd
	var order := String(b["current_order"])
	var prof: Dictionary = ORDER_PROFILES[order]
	var enemy_stance := String(b["enemy_stance"])
	var bseed := int(b["battle_seed"])
	var bid := int(b["id"])

	_layout_formations(b, order, rnd)

	var ally_off := float(prof["offense_mult"]) * float(prof["flank_mult"])
	var ally_def := float(prof["defense_mult"])
	var brace_mult := float(prof["enemy_brace_trigger"]) if enemy_stance == "braced_spears" else 1.0
	if enemy_stance == "skirmish_raiders" and order == "CHARGE":
		ally_off *= 1.35
		brace_mult = 0.70

	b["flank_mult_applied"] = snappedf(float(prof["flank_mult"]), 0.01)

	var ally_power := float(a_alive) * 20.5 * ally_off * (0.75 + 0.25 * (float(b["ally_morale"]) / 100.0))
	var enemy_power := float(e_alive) * 21.5 * brace_mult * (0.75 + 0.25 * (float(b["enemy_morale"]) / 100.0))

	var e_hits := _apply_squad_damage(enemies, ally_power / (1.05 if enemy_stance == "shieldwall" else 1.0), bseed, bid * 17 + 1, rnd)
	var a_hits := _apply_squad_damage(allies, enemy_power / maxf(0.4, ally_def), bseed, bid * 17 + 2, rnd)

	var a_after := _count_alive(allies)
	var e_after := _count_alive(enemies)
	var a_lost := a_alive - a_after
	var e_lost := e_alive - e_after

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

	if String(b["status"]) == "concluded":
		_emit_battle_outcome_notice(b, sim_tick)

	return {"ok": true, "battle": _public_summary(b)}


func resolve_with_order(owner_slot: int, battle_id: int, order: String, max_rounds: int = 8, sim_tick: int = 0) -> Dictionary:
	var ord_res := issue_order(owner_slot, battle_id, order)
	if not bool(ord_res["ok"]):
		return ord_res
	if max_rounds < 1 or max_rounds > 30:
		return {"ok": false, "error": "max_rounds must be in [1, 30]"}
	var b: Dictionary = battles[battle_id]
	for _r in max_rounds:
		if String(b["status"]) != "active":
			break
		var sr := step_round(owner_slot, battle_id, sim_tick)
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
		_emit_battle_outcome_notice(b, sim_tick)
	var res := _public_summary(b)
	res["ok"] = true
	return res


func _emit_battle_outcome_notice(b: Dictionary, sim_tick: int) -> void:
	if notice_feed == null:
		return
	var owner_slot := int(b["owner_slot"])
	if not NoticeFeed.is_valid_slot(owner_slot) or not notice_feed.has_slot(owner_slot):
		return
	var sid := int(b["settlement_id"])
	var outcome := String(b["outcome"])
	var order := String(b["current_order"])
	var a_lost := int(b["ally_start"]) - _count_alive(b["allies"] as Array)
	var e_lost := int(b["enemy_start"]) - _count_alive(b["enemies"] as Array)
	var eid := (11 << 56) | next_notice_seq
	next_notice_seq += 1
	var summary := "Warband battle (%s): %s (-%d allies, -%d foes)." % [order, outcome.replace("_", " "), a_lost, e_lost]
	var base_ctx := {
		"event_id": eid,
		"settlement_id": sid,
		"player_settlement_id": sid,
		"in_settlement": true,
		"is_actor": true,
		"player_caused": true,
		"tick": sim_tick,
		"now_ms": (sim_tick + next_notice_seq * 4) * 1000,
		"importance": 0.85,
		"text": summary,
	}
	notice_feed.push_event(owner_slot, "Battle", base_ctx)
	if outcome.find("rout") >= 0:
		var eid_r := (11 << 56) | next_notice_seq
		next_notice_seq += 1
		var r_ctx := base_ctx.duplicate()
		r_ctx["event_id"] = eid_r
		notice_feed.push_event(owner_slot, "Rout", r_ctx)
	var eid_d := (11 << 56) | next_notice_seq
	next_notice_seq += 1
	var d_ctx := base_ctx.duplicate()
	d_ctx["event_id"] = eid_d
	if outcome.begins_with("victory"):
		notice_feed.push_deed(owner_slot, "Defeat", d_ctx)
	else:
		notice_feed.push_deed(owner_slot, "Yield", d_ctx)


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
		var front_pool := mini(living.size(), maxi(3, int(round(float(living.size()) * 0.55))))
		var pick := RealmRng.draw_int_range(bseed, entity_key, RealmRng.STREAM_POL_BATTLE, rnd * 100 + k, 0, 0, front_pool - 1)
		var idx := living[pick]
		var f: Dictionary = squad[idx]
		if not bool(f["alive"]):
			continue
		var jitter := 0.85 + RealmRng.draw_f01(bseed, entity_key, RealmRng.STREAM_POL_BATTLE, rnd * 100 + k, 1) * 0.30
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

	for i in ne:
		var row := int(floor(float(i) / 9.0))
		var col := i % 9
		var cols_in_row := mini(9, ne - row * 9)
		var x := (float(col) - float(cols_in_row - 1) * 0.5) * 2.2
		var z := 5.5 + float(row) * 2.1
		(enemies[i] as Dictionary)["x"] = snappedf(x, 0.05)
		(enemies[i] as Dictionary)["z"] = snappedf(z, 0.05)

	for i in na:
		var x := 0.0
		var z := -7.5
		match order:
			"HOLD":
				var row := int(floor(float(i) / 9.0))
				var col := i % 9
				var cols_in_row := mini(9, na - row * 9)
				x = (float(col) - float(cols_in_row - 1) * 0.5) * 1.85
				z = -5.5 - float(row) * 1.7 + t * 1.5
			"CHARGE":
				var rank := int(floor((-1.0 + sqrt(1.0 + 8.0 * float(i))) * 0.5))
				var pos_in_rank := i - int(floor(float(rank * (rank + 1)) * 0.5))
				x = (float(pos_in_rank) - float(rank) * 0.5) * 1.75
				z = (2.8 - float(rank) * 1.75) * t + (-6.0 - float(rank) * 1.6) * (1.0 - t)
			"FLANK":
				if i < 4:
					x = (float(i) - 1.5) * 2.4
					z = -4.2 + t * 2.5
				else:
					var wi := i - 4
					var side := -1.0 if (wi % 2 == 0) else 1.0
					var k := int(floor(float(wi) * 0.5))
					var arc_ang := deg_to_rad(15.0 + float(k) * 14.0 + t * 38.0)
					x = side * (9.5 + cos(arc_ang) * 5.2)
					z = -2.5 + sin(arc_ang) * 9.5 + t * 2.2
			_:
				var row := int(floor(float(i) / 9.0))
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
	summary["battle_hash"] = RealmRng.hash_variant(summary)
	return summary


func slot_hash(owner_slot: int) -> String:
	var mine: Dictionary = {}
	for bid: int in WorldSilhouettes.sorted_int_keys(battles):
		var b: Dictionary = battles[bid]
		if int(b["owner_slot"]) == owner_slot:
			mine[RealmRng.to_hex64(bid)] = b
	return RealmRng.hash_variant(mine)


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ==============================================================================
# SAVEGAME `WARB` WORLD CHUNK (lossless $i64 envelope JSON)
# ==============================================================================

func to_save_dict() -> Dictionary:
	var b_out: Dictionary = {}
	for bid: int in WorldSilhouettes.sorted_int_keys(battles):
		b_out[RealmRng.to_hex64(bid)] = (battles[bid] as Dictionary).duplicate(true)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"next_battle_id": next_battle_id,
		"next_notice_seq": next_notice_seq,
		"battles": b_out,
	}


func to_dict() -> Dictionary:
	return to_save_dict()


static func _as_int(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).has(RealmRng.I64_TAG):
		return RealmRng.from_hex64((v as Dictionary)[RealmRng.I64_TAG], false)
	return {"ok": false, "value": 0}


static func _parse_id_key(ks: String) -> Dictionary:
	var hx := RealmRng.from_hex64(ks, false)
	if bool(hx["ok"]):
		return {"ok": true, "value": int(hx["value"])}
	if ks.is_valid_int():
		return {"ok": true, "value": ks.to_int()}
	return {"ok": false, "value": 0}


func from_save_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "WARB snapshot must be Dictionary"}
	var d: Dictionary = raw
	if d.has("schema_version"):
		var sv := _as_int(d["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported WARB schema_version"}
	for req: String in ["world_seed", "next_battle_id", "battles"]:
		if not d.has(req):
			return {"ok": false, "error": "WARB snapshot missing key: %s" % req}

	var p_seed := _as_int(d["world_seed"])
	var p_nb := _as_int(d["next_battle_id"])
	var p_ns := _as_int(d.get("next_notice_seq", 1))
	if not bool(p_seed["ok"]) or not bool(p_nb["ok"]) or not bool(p_ns["ok"]):
		return {"ok": false, "error": "corrupt header ints in WARB snapshot"}
	if int(p_nb["value"]) < 1 or int(p_ns["value"]) < 1:
		return {"ok": false, "error": "invalid counter in WARB snapshot"}
	if not (d["battles"] is Dictionary):
		return {"ok": false, "error": "WARB battles must be Dictionary"}

	var new_battles: Dictionary = {}
	for hk_v in (d["battles"] as Dictionary).keys():
		var pk := _parse_id_key(String(hk_v))
		var row_v: Variant = (d["battles"] as Dictionary)[hk_v]
		if not bool(pk["ok"]) or not (row_v is Dictionary):
			return {"ok": false, "error": "corrupt battle row in WARB snapshot"}
		var dec_r := WorldSilhouettes.normalize_loaded_value(row_v)
		if not bool(dec_r["ok"]) or not (dec_r["value"] is Dictionary):
			return {"ok": false, "error": "corrupt battle payload in WARB snapshot"}
		var bd: Dictionary = (dec_r["value"] as Dictionary).duplicate(true)
		var p_owner := _as_int(bd.get("owner_slot", -1))
		if not bool(p_owner["ok"]) or int(p_owner["value"]) < 0:
			return {"ok": false, "error": "negative or invalid owner_slot in WARB snapshot"}
		if not (String(bd.get("current_order", "")) in VALID_ORDERS):
			return {"ok": false, "error": "invalid current_order in WARB snapshot"}
		if not (String(bd.get("enemy_stance", "")) in VALID_ENEMY_STANCES):
			return {"ok": false, "error": "invalid enemy_stance in WARB snapshot"}
		new_battles[int(pk["value"])] = bd

	world_seed = int(p_seed["value"])
	next_battle_id = int(p_nb["value"])
	next_notice_seq = int(p_ns["value"])
	battles = new_battles
	return {"ok": true, "error": ""}


func from_dict(raw: Variant) -> Dictionary:
	return from_save_dict(raw)
