class_name RankGatedPoliticalActions
extends PoliticalActions
## P5: the Council page's political verbs in the live valley, gated by the slot's FactionLedger rank in the realm
## that holds the valley (rank verb `council_seat`, Elder, data/progression/rank_privileges.json). A refusal names
## the rank (and the standing) the seat asks. `gate` is ValleyRankVerbs.gate (slot, verb_id) -> {ok, reason_text};
## without one every verb is open (the plain PoliticalActions).

const SEAT_VERB := "council_seat"

var gate: Callable = Callable()


func _init(sim_ref: NotablesV2Sim, p_notice_feed: NoticeFeed = null, p_gate: Callable = Callable()) -> void:
	var zzt := Time.get_ticks_usec()
	super(sim_ref, p_notice_feed)
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd _init:15")
	gate = p_gate


func _seat(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not gate.is_valid():
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd _seat:21")
	var g: Variant = gate.call(slot, SEAT_VERB)
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd _seat:22")
	if g is Dictionary and not bool((g as Dictionary).get("ok", false)):
		return {"ok": false, "error": String((g as Dictionary).get("reason_text", "Refused: no council seat.")),
			"reason": String((g as Dictionary).get("reason", "rank"))}
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd _seat:25")
	return {"ok": true}


func back_ambition(slot: int, notable_id: int, ambition_id: String, coin_gift: int = 0, clear_blocker: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _seat(slot)
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd back_ambition:30")
	if not bool(s["ok"]):
		return s
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd back_ambition:32")
	return super(slot, notable_id, ambition_id, coin_gift, clear_blocker)


func lobby_policy(slot: int, realm_id: int, policy_id: String, support: bool = true, coin_spent: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _seat(slot)
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd lobby_policy:37")
	if not bool(s["ok"]):
		return s
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd lobby_policy:39")
	return super(slot, realm_id, policy_id, support, coin_spent)


func endorse_candidate(slot: int, realm_id: int, candidate_id: int, bribe_coin: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _seat(slot)
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd endorse_candidate:44")
	if not bool(s["ok"]):
		return s
	zzt = LoadTrace.zz(zzt, "rank_gated_political_actions.gd endorse_candidate:46")
	return super(slot, realm_id, candidate_id, bribe_coin)
