class_name ElectionCampaignModel
extends SessionCardsModel
## Player-Facing Election Campaigns & Ballot-Day Ledger Model, headless (G-45).
##
## Binds live to `ValleySession.ensure_election_sim(player_slot)` (`ElectionCampaignSim`) and routes
## every campaign verb strictly through `ValleySession.submit_sim_command()` (`election_stand`,
## `election_lobby`, `election_bribe`, `election_smear`, `election_speech`, `election_tally`)
## with automatic `ValleyPurse` reconciliation.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-election-campaign-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _sim() -> ElectionCampaignSim:
	if session == null or not session.has_method(&"ensure_election_sim"):
		return null
	var e: Variant = session.call(&"ensure_election_sim", player_slot)
	return e as ElectionCampaignSim if e is ElectionCampaignSim else null


func _slot_cand_id() -> String:
	return "slot_%d" % player_slot


func _platform_label(sim: ElectionCampaignSim, platform_id: String) -> String:
	var key := "election.platform.%s" % platform_id
	if strings.has_key(key):
		return t(key)
	if sim != null:
		for p_v: Variant in sim.rules().get("platforms", []):
			if p_v is Dictionary and String((p_v as Dictionary).get("id", "")) == platform_id:
				var lbl := String((p_v as Dictionary).get("label", ""))
				if lbl != "":
					return lbl
	return platform_id.replace("_", " ").capitalize()


func _trait_label(trait_id: String) -> String:
	var key := "election.trait.%s" % trait_id
	if strings.has_key(key):
		return t(key)
	return trait_id.replace("_", " ").capitalize()


func _seat_title(seat_id: String, settlement_id: int) -> String:
	var seat_clean := seat_id.strip_edges()
	var seat_label := seat_clean.replace("_", " ").capitalize() if seat_clean != "" else ""
	var place := ""
	if settlement_id > 0 and session != null and session.has_method(&"settlement_name"):
		place = String(session.call(&"settlement_name", settlement_id)).strip_edges()
	if place != "" and RegEx.create_from_string("\\d{6,}").search(seat_clean) != null:   # a Chronicle id is no seat's name
		return t("election.seat_of_place", {"place": place})
	if seat_label != "" and place != "":
		return t("election.seat_title_place", {"seat": seat_label, "place": place})
	if seat_label != "":
		return t("election.seat_title", {"seat": seat_label})
	return t("election.seat_untitled")


func _top_traits_text(traits_v: Variant, limit: int = 2) -> String:
	if not (traits_v is Dictionary):
		return ""
	var td: Dictionary = traits_v
	var pairs: Array = []
	var keys := td.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for k_v: Variant in keys:
		var k := String(k_v)
		var v := int(td[k_v])
		if abs(v) >= 20:
			pairs.append([abs(v), k])
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) > int(b[0])
		return String(a[1]) < String(b[1]))
	var labels: Array[String] = []
	for p: Array in pairs.slice(0, limit):
		labels.append(_trait_label(String(p[1])))
	return ", ".join(labels)


# ------------------------------------------------------------------ cards

func campaign_cards() -> Array:
	var out: Array = []
	var sim := _sim()
	if sim == null:
		return out
	var my_cid := _slot_cand_id()
	var min_rank := int(sim.rules().get("min_stand_rank", 2))
	var cids := sim.campaigns.keys()
	cids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for cid_v: Variant in cids:
		var cid := int(cid_v)
		var c: Dictionary = sim.campaigns[cid_v]
		var seat_id := String(c.get("seat_id", ""))
		var setl_id := int(c.get("settlement_id", 0))
		var state := String(c.get("state", "open"))
		var is_open := state == "open"
		var ballot_day := int(c.get("ballot_day", sim.current_day))
		var days_left := maxi(0, ballot_day - sim.current_day)
		var cands: Dictionary = c.get("candidates", {}) if c.get("candidates") is Dictionary else {}
		var electors: Dictionary = c.get("electors", {}) if c.get("electors") is Dictionary else {}
		var standing := cands.has(my_cid)
		var winner_id := String(c.get("winner_id", ""))
		var won := (not is_open) and winner_id == my_cid
		var tally_d: Dictionary = c.get("tally", {}) if c.get("tally") is Dictionary else {}
		var votes_map: Dictionary = tally_d.get("votes", {}) if tally_d.get("votes") is Dictionary else {}

		var lines: Array = []
		if is_open:
			lines.append(tp("election.days_until_ballot", days_left) if days_left > 0 else t("election.ballot_today"))
		else:
			var w_cand: Dictionary = cands.get(winner_id, {}) if cands.get(winner_id) is Dictionary else {}
			var w_name := String(w_cand.get("name", "")).strip_edges()
			if w_name == "":
				w_name = winner_id if winner_id != "" else t("election.candidate_unnamed")
			var w_votes := int(tally_d.get("winner_votes", 0))
			lines.append(t("election.winner_line", {
				"winner": w_name,
				"votes": tp("election.vote_count", w_votes),
			}))
		lines.append(t("election.field_line", {
			"candidates": tp("election.candidate_count", cands.size()),
			"electors": tp("election.elector_count", electors.size()),
		}))
		if standing:
			var my_cand: Dictionary = cands[my_cid]
			lines.append(t("election.standing_line", {
				"platform": _platform_label(sim, String(my_cand.get("platform_id", ""))),
			}))
			lines.append(t("election.momentum_scandal_line", {
				"momentum": int(my_cand.get("momentum_bp", 0)),
				"scandal": int(my_cand.get("scandal_bp", 0)),
			}))
		elif is_open:
			lines.append(t("election.min_rank_line", {"rank": min_rank}))

		var badge := status("info", "election.status.open")
		if not is_open:
			if won:
				badge = status("ready", "election.status.won")
			elif standing:
				badge = status("blocked", "election.status.lost")
			else:
				badge = status("idle", "election.status.closed")
		elif standing:
			var my_scandal := int((cands[my_cid] as Dictionary).get("scandal_bp", 0))
			if my_scandal >= 300:
				badge = status("warning", "election.status.scandal")
			elif days_left == 0:
				badge = status("caution", "election.status.ballot_due")
			else:
				badge = status("active", "election.status.running")

		var cand_rows: Array = []
		var ckeys := cands.keys()
		ckeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for ck_v: Variant in ckeys:
			var ck := String(ck_v)
			var cd: Dictionary = cands[ck]
			cand_rows.append({
				"candidate_id": ck,
				"name": String(cd.get("name", ck)),
				"slot": int(cd.get("slot", -1)),
				"is_self": ck == my_cid,
				"platform_id": String(cd.get("platform_id", "")),
				"momentum_bp": int(cd.get("momentum_bp", 0)),
				"scandal_bp": int(cd.get("scandal_bp", 0)),
				"votes": int(votes_map.get(ck, 0)),
			})

		var card_d := card(
			"election.campaign.%d" % cid,
			_seat_title(seat_id, setl_id),
			lines,
			badge,
			is_open,
			"" if is_open else t("election.closed_reason")
		)
		card_d["campaign_id"] = cid
		card_d["seat_id"] = seat_id
		card_d["settlement_id"] = setl_id
		card_d["state"] = state
		card_d["ballot_day"] = ballot_day
		card_d["days_left"] = days_left
		card_d["standing"] = standing
		card_d["winner_id"] = winner_id
		card_d["won"] = won
		card_d["candidate_count"] = cands.size()
		card_d["elector_count"] = electors.size()
		card_d["candidates"] = cand_rows
		out.append(card_d)
	return out


func platform_cards() -> Array:
	var out: Array = []
	var sim := _sim()
	if sim == null:
		return out
	var rules := sim.rules()
	var min_rank := int(rules.get("min_stand_rank", 2))
	var platforms: Variant = rules.get("platforms", [])
	if not (platforms is Array):
		return out

	for p_v: Variant in (platforms as Array):
		if not (p_v is Dictionary):
			continue
		var p: Dictionary = p_v
		var pid := String(p.get("id", "")).strip_edges()
		if pid == "":
			continue
		var tw: Dictionary = p.get("trait_weights", {}) if p.get("trait_weights") is Dictionary else {}
		var fav_pairs: Array = []
		var opp_pairs: Array = []
		var tkeys := tw.keys()
		tkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for tk_v: Variant in tkeys:
			var tk := String(tk_v)
			var w := int(tw[tk_v])
			if w > 0:
				fav_pairs.append([w, tk])
			elif w < 0:
				opp_pairs.append([-w, tk])
		fav_pairs.sort_custom(func(a: Array, b: Array) -> bool:
			if int(a[0]) != int(b[0]):
				return int(a[0]) > int(b[0])
			return String(a[1]) < String(b[1]))
		opp_pairs.sort_custom(func(a: Array, b: Array) -> bool:
			if int(a[0]) != int(b[0]):
				return int(a[0]) > int(b[0])
			return String(a[1]) < String(b[1]))

		var fav_labels: Array[String] = []
		for fp: Array in fav_pairs:
			fav_labels.append(_trait_label(String(fp[1])))
		var opp_labels: Array[String] = []
		for op: Array in opp_pairs:
			opp_labels.append(_trait_label(String(op[1])))

		var lines: Array = []
		if not fav_labels.is_empty():
			lines.append(t("election.platform.favors", {"traits": ", ".join(fav_labels)}))
		if not opp_labels.is_empty():
			lines.append(t("election.platform.opposes", {"traits": ", ".join(opp_labels)}))
		lines.append(t("election.min_rank_line", {"rank": min_rank}))

		var card_d := card(
			"election.platform.%s" % pid,
			_platform_label(sim, pid),
			lines,
			status("ready", "election.platform.available"),
			true
		)
		card_d["platform_id"] = pid
		card_d["trait_weights"] = tw.duplicate(true)
		out.append(card_d)
	return out


func elector_cards(campaign_id: int) -> Array:
	var out: Array = []
	var sim := _sim()
	if sim == null or not sim.campaigns.has(campaign_id):
		return out
	var c: Dictionary = sim.campaigns[campaign_id]
	var is_open := String(c.get("state", "open")) == "open"
	var cands: Dictionary = c.get("candidates", {}) if c.get("candidates") is Dictionary else {}
	var electors: Dictionary = c.get("electors", {}) if c.get("electors") is Dictionary else {}
	var tally_d: Dictionary = c.get("tally", {}) if c.get("tally") is Dictionary else {}
	var ballots: Dictionary = tally_d.get("ballots", {}) if tally_d.get("ballots") is Dictionary else {}
	var my_cid := _slot_cand_id()
	var standing := cands.has(my_cid)
	var my_cand: Dictionary = cands[my_cid] if standing else {}
	var bribe_min := int(sim.rules().get("bribe_min_units", 25))
	var bribe_pv := price_preview(bribe_min)

	var ckeys := cands.keys()
	ckeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var eids := electors.keys()
	eids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for eid_v: Variant in eids:
		var eid := int(eid_v)
		var e: Dictionary = electors[eid_v]
		var raw_name := String(e.get("name", "")).strip_edges()
		var ename := raw_name if raw_name != "" else t("election.elector_unnamed", {"id": eid})

		var best_cid := ""
		var best_score := -2147483647
		var my_score := 0
		for ck_v: Variant in ckeys:
			var ck := String(ck_v)
			var sc := sim.score_candidate_for_elector(c, e, cands[ck] as Dictionary)
			if ck == my_cid:
				my_score = sc
			if best_cid == "" or sc > best_score:
				best_cid = ck
				best_score = sc

		var lobby_bp := int((my_cand.get("lobby_bp_by_elector", {}) as Dictionary).get(eid, 0)) if standing else 0
		var bribe_bp := int((my_cand.get("bribe_bp_by_elector", {}) as Dictionary).get(eid, 0)) if standing else 0
		var trait_text := _top_traits_text(e.get("traits", {}))

		var lines: Array = []
		if not is_open and ballots.has(eid):
			var b: Dictionary = ballots[eid]
			var bcid := String(b.get("candidate_id", ""))
			var bcand: Dictionary = cands.get(bcid, {}) if cands.get(bcid) is Dictionary else {}
			var bname := String(bcand.get("name", "")).strip_edges()
			if bname == "":
				bname = bcid if bcid != "" else t("election.candidate_unnamed")
			lines.append(t("election.elector.voted_for", {"candidate": bname}))
		elif standing:
			lines.append(t("election.elector.score_line", {"score": my_score}))
			if best_cid == my_cid:
				lines.append(t("election.elector.leaning_you"))
			elif best_cid != "":
				var lcand: Dictionary = cands.get(best_cid, {}) if cands.get(best_cid) is Dictionary else {}
				var lname := String(lcand.get("name", best_cid))
				lines.append(t("election.elector.leaning_other", {"candidate": lname}))
		elif best_cid != "":
			var lcand2: Dictionary = cands.get(best_cid, {}) if cands.get(best_cid) is Dictionary else {}
			var lname2 := String(lcand2.get("name", best_cid))
			lines.append(t("election.elector.leaning_other", {"candidate": lname2}))

		if standing and (lobby_bp > 0 or bribe_bp > 0):
			lines.append(t("election.elector.influence_line", {"lobby": lobby_bp, "bribe": bribe_bp}))
		if trait_text != "":
			lines.append(t("election.elector.traits_line", {"traits": trait_text}))

		var badge := status("info", "election.elector.undecided")
		if not is_open:
			var voted_self := ballots.has(eid) and String((ballots[eid] as Dictionary).get("candidate_id", "")) == my_cid
			badge = status("ready", "election.elector.backed_you") if voted_self else status("idle", "election.elector.ballot_cast")
		elif standing:
			if best_cid == my_cid:
				badge = status("ready", "election.elector.leaning_self_badge")
			elif my_score >= best_score - 120:
				badge = status("caution", "election.elector.persuadable")
			else:
				badge = status("warning", "election.elector.opposed")

		var can_act := is_open and standing
		var why := ""
		if not is_open:
			why = t("election.closed_reason")
		elif not standing:
			why = t("election.must_stand_reason")

		var card_d := card("election.elector.%d.%d" % [campaign_id, eid], ename, lines, badge, can_act, why)
		card_d["campaign_id"] = campaign_id
		card_d["elector_id"] = eid
		card_d["standing"] = standing
		card_d["score_bp"] = my_score
		card_d["leading_candidate_id"] = best_cid
		card_d["leading_score_bp"] = best_score
		card_d["lobby_bp"] = lobby_bp
		card_d["bribe_bp"] = bribe_bp
		card_d["bribe_min_units"] = bribe_min
		card_d["bribe_price"] = bribe_pv
		out.append(card_d)
	return out


func ledger_card() -> Dictionary:
	var sim := _sim()
	if sim == null:
		return card("election.ledger", t("election.ledger.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))
	var sl: Dictionary = sim.slot_ledgers.get(player_slot, {}) if sim.slot_ledgers.get(player_slot) is Dictionary else {}
	var actions := int(sl.get("actions", 0))
	var bribes := int(sl.get("bribes_paid", 0))
	var smears := int(sl.get("smears_made", 0))
	var speeches := int(sl.get("speeches_given", 0))
	var wins := int(sl.get("elections_won", 0))
	var deeds: Array = sl.get("deeds", []) if sl.get("deeds") is Array else []

	var my_cid := _slot_cand_id()
	var open_count := 0
	var active_runs := 0
	var cids := sim.campaigns.keys()
	cids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for cid_v: Variant in cids:
		var c: Dictionary = sim.campaigns[cid_v]
		if String(c.get("state", "")) == "open":
			open_count += 1
			var cands: Dictionary = c.get("candidates", {}) if c.get("candidates") is Dictionary else {}
			if cands.has(my_cid):
				active_runs += 1

	var lines: Array = [
		tp("election.ledger.open_campaigns", open_count),
		tp("election.ledger.wins", wins),
		t("election.ledger.actions_line", {"actions": actions, "speeches": speeches}),
	]
	if bribes > 0 or smears > 0:
		lines.append(t("election.ledger.dark_arts_line", {"bribes": bribes, "smears": smears}))
	lines.append(purse_line())

	var badge := status("idle", "election.ledger.quiet")
	if active_runs > 0:
		badge = status("active", "election.status.running")
	elif wins > 0:
		badge = status("ready", "election.status.won")
	elif open_count > 0:
		badge = status("info", "election.status.open")

	var card_d := card("election.ledger", t("election.ledger.title"), lines, badge, true)
	card_d["current_day"] = sim.current_day
	card_d["open_campaigns"] = open_count
	card_d["active_runs"] = active_runs
	card_d["actions"] = actions
	card_d["bribes_paid"] = bribes
	card_d["smears_made"] = smears
	card_d["speeches_given"] = speeches
	card_d["elections_won"] = wins
	card_d["deeds_count"] = deeds.size()
	card_d["min_stand_rank"] = int(sim.rules().get("min_stand_rank", 2))
	card_d["bribe_min_units"] = int(sim.rules().get("bribe_min_units", 25))
	return card_d


# ------------------------------------------------------------------ actions (CommandBus)

func stand(campaign_id: int, platform_id: String, rank: int = 2, display_name: String = "") -> Dictionary:
	var args := {
		"campaign_id": campaign_id,
		"platform_id": platform_id,
		"rank": rank,
	}
	if display_name != "":
		args["display_name"] = display_name
	return submit("election_stand", args)


func lobby(campaign_id: int, elector_id: int) -> Dictionary:
	return submit("election_lobby", {
		"campaign_id": campaign_id,
		"elector_id": elector_id,
	})


func bribe(campaign_id: int, elector_id: int, offer_units: int, witnesses: int = -1) -> Dictionary:
	var args := {
		"campaign_id": campaign_id,
		"elector_id": elector_id,
		"offer_units": offer_units,
	}
	if witnesses >= 0:
		args["witnesses"] = witnesses
	return submit("election_bribe", args)


func smear(campaign_id: int, target_candidate_id: String, claim_tag: String) -> Dictionary:
	return submit("election_smear", {
		"campaign_id": campaign_id,
		"target_candidate_id": target_candidate_id,
		"claim_tag": claim_tag,
	})


func deliver_speech(campaign_id: int, platform_id: String) -> Dictionary:
	return submit("election_speech", {
		"campaign_id": campaign_id,
		"platform_id": platform_id,
	})


func tally(campaign_id: int) -> Dictionary:
	var r := submit("election_tally", {
		"campaign_id": campaign_id,
	})
	var hour := int((r["result"] as Dictionary).get("count_hour", -1))
	if not bool(r["ok"]) and hour >= 0:       # the town counts at its own hour, and the refusal says when
		r["message"] = t("election.count_at_hour", {"hour": "%02d:00" % hour})
		r["error"] = {"family": "not_ready", "text": r["message"], "detail": "not_yet"}
	return r


func snapshot(campaign_id: int = 0) -> Dictionary:
	var c_cards := campaign_cards()
	var focus_cid := campaign_id
	if focus_cid <= 0 and not c_cards.is_empty():
		focus_cid = int((c_cards[0] as Dictionary).get("campaign_id", 0))
		for cv: Variant in c_cards:
			var cd: Dictionary = cv
			if String(cd.get("state", "")) == "open":
				focus_cid = int(cd.get("campaign_id", focus_cid))
				break
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"ledger": ledger_card(),
		"campaigns": c_cards,
		"platforms": platform_cards(),
		"focus_campaign_id": focus_cid,
		"electors": elector_cards(focus_cid) if focus_cid > 0 else [],
	}
