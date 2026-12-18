class_name RankGatedPoliticalActions
extends PoliticalActions
## P5: the Council page's political verbs in the live valley, gated by the slot's FactionLedger rank in the realm
## that holds the valley (rank verb `council_seat`, Elder, data/progression/rank_privileges.json). A refusal names
## the rank (and the standing) the seat asks. `gate` is ValleyRankVerbs.gate (slot, verb_id) -> {ok, reason_text};
## without one every verb is open (the plain PoliticalActions).

const SEAT_VERB := "council_seat"

var gate: Callable = Callable()


func _init(sim_ref: NotablesV2Sim, p_notice_feed: NoticeFeed = null, p_gate: Callable = Callable()) -> void:
	super(sim_ref, p_notice_feed)
	gate = p_gate


func _seat(slot: int) -> Dictionary:
	if not gate.is_valid():
		return {"ok": true}
	var g: Variant = gate.call(slot, SEAT_VERB)
	if g is Dictionary and not bool((g as Dictionary).get("ok", false)):
		return {"ok": false, "error": String((g as Dictionary).get("reason_text", "Refused: no council seat.")),
			"reason": String((g as Dictionary).get("reason", "rank"))}
	return {"ok": true}


func back_ambition(slot: int, notable_id: int, ambition_id: String, coin_gift: int = 0, clear_blocker: bool = false) -> Dictionary:
	var s := _seat(slot)
	if not bool(s["ok"]):
		return s
	return super(slot, notable_id, ambition_id, coin_gift, clear_blocker)


func lobby_policy(slot: int, realm_id: int, policy_id: String, support: bool = true, coin_spent: int = 0) -> Dictionary:
	var s := _seat(slot)
	if not bool(s["ok"]):
		return s
	return super(slot, realm_id, policy_id, support, coin_spent)


func endorse_candidate(slot: int, realm_id: int, candidate_id: int, bribe_coin: int = 0) -> Dictionary:
	var s := _seat(slot)
	if not bool(s["ok"]):
		return s
	return super(slot, realm_id, candidate_id, bribe_coin)
