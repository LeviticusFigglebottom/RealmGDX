class_name QuestDirector
extends RefCounted
## M4 Quest Beat Engine & Live Chronicle Situation Director.
## - Reads Chronicle strictly via `chronicle.view()` (ChronicleView) and read-only Chronicle getters.
## - Submits player actions strictly via `chronicle.submit_deed(...)` / `chronicle.submit(...)` keyed by `player_slot: int`.
## - Deterministic: zero unseeded randi()/randf()/randomize(); all choices seeded from `(world_seed, situation_id, beat_idx)`.
## - Zero player singletons (`MULTIPLAYER_READY.md`).

const _QuestData = preload("res://quests/quest_data.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const TICKS_PER_YEAR := 518400

const MONTH_NAMES: Array[String] = _ChronicleFormat.MONTH_NAMES

const TAVERN_NAMES: Array[String] = [
	"The Hearth & Barrel", "The Crooked Lantern", "The Millwheel Inn",
	"The Sunken Flagon", "The Copper Kettle", "The Red Goose"
]

const RIVAL_NAMES: Array[String] = [
	"Aldric Longstride", "Maren Ironhand", "Bram Quickblade",
	"Hilda Greycloak", "Tovin Redspear", "Sera Thornhill"
]

const MALE_GIVEN_NAMES: Array[String] = [
	"Aldric", "Cedric", "Fulk", "Hamon", "Jory", "Leofric", "Njal", "Odo",
	"Sigurd", "Ulf", "Yvain", "Ansel", "Corwin", "Emeric", "Frey", "Godric",
	"Ivo", "Osric", "Aldwin", "Bram", "Alden", "Tovin", "Hal"
]

const FEMALE_GIVEN_NAMES: Array[String] = [
	"Brana", "Dagna", "Edda", "Gisla", "Isolde", "Katla", "Maud", "Petra",
	"Ragna", "Thora", "Bertha", "Delia", "Hilde", "Juta", "Maren", "Hilda", "Sera"
]

const COMPLICATION_TITLES := {
	"shortage:feud": "Accusations of Hoarding",
	"shortage:heresy": "Doomsday Preacher",
	"shortage:threat": "Desperate Brigands",
	"feud:debt": "Hired Muscle on Credit",
	"feud:threat": "Sellswords Gone Rogue",
	"feud:missing_person": "Runaway Heirs",
	"threat:missing_person": "Taken in the Raid",
	"threat:plot_forming": "Hidden Patron",
	"threat:shortage": "Raided Stores",
	"debt:feud": "Bitter Seizure",
	"debt:missing_person": "Debtor in Flight",
	"debt:lost_item": "Heirloom Sold On",
	"missing_person:threat": "Tracks to a Lair",
	"missing_person:feud": "Elopement & Bad Blood",
	"missing_person:heresy": "Chalk on the Lintel",
	"caravan_missing:threat": "Raiders Holding the Road",
	"caravan_missing:shortage": "Empty Market Stalls",
	"caravan_missing:debt": "Creditors at the Gate",
}

const COMPLICATION_PROSE := {
	"shortage:feud": "Hungry households in #place# accuse the local merchants of hoarding #good#, and tempers are flaring in the market.",
	"shortage:heresy": "A wandering preacher in #place# declares the empty stores are heaven's judgment, drawing a restless crowd.",
	"shortage:threat": "Desperate folk driven out by the shortage have set up a brigand camp along the road outside #place#.",
	"feud:debt": "One of the feuding houses in #place# has fallen deep into debt to hire armed kinsmen.",
	"feud:threat": "The hired blades brought into #place# for the feud have begun preying on travellers along the road.",
	"feud:missing_person": "A child of one feuding house has vanished from #place# — folk whisper they slipped away with kin from the rival hearth.",
	"threat:missing_person": "During the latest raid near #place#, the attackers carried off a local townsfolk into the hills.",
	"threat:plot_forming": "Captured supplies bear a lordly wax seal — someone of high rank is secretly funding the raiders troubling #place#.",
	"threat:shortage": "Raiders struck the outlying barns and herds of #place#, leaving the town's stores dangerously thin.",
	"debt:feud": "Bailiffs moving to seize collateral in #place# have turned a ledger dispute into open hostility between two households.",
	"debt:missing_person": "Pressed past endurance by creditors, #debtor# has slipped out of #place# under cover of night.",
	"debt:lost_item": "The pawned heirloom pledged in #place# has already been sold on to a passing pedlar.",
	"missing_person:threat": "Lantern searchers outside #place# found fresh tracks leading straight toward a hostile camp beyond the ridge.",
	"missing_person:feud": "Rumour spreads through #place# that #subject# fled willingly with a rival's kin, sparking bitter accusations between both families.",
	"missing_person:heresy": "Strange chalk marks left near #subject#'s threshold point toward a secretive gathering outside #place#.",
	"caravan_missing:threat": "The highwaymen who took #giver#'s wagons have entrenched themselves along the #origin# road, threatening all traffic to #goal#.",
	"caravan_missing:shortage": "With #giver#'s cargo of #good# overdue from #origin#, market stalls in #goal# are beginning to run dry.",
	"caravan_missing:debt": "With the wagons still unaccounted for, #giver#'s creditors in #goal# are pressing hard for repayment.",
}

const FALLBACK_BEAT_PROSE := {
	"sympathetic_target.hook": "Smoke rises above the trees near #place#, and the watch warns that raiders are watching the road.",
	"cursed_item.choice": "You weigh what to do with the blighted keepsake: hand it over as promised, seek a shrine to lift the hex, keep its strange power, or bury it deep.",
	"doesnt_want_found.choice": "Now that you have found #subject#, the choice is yours: bring them home against their will, carry back the plain truth, tell a kind lie, or mend the rift.",
	"double_hire.hire_A": "#subject0# draws you aside in #place# and presses silver into your palm to tip the quarrel their way.",
	"hidden_culprit.choice": "With the hoarded stores uncovered in #place#, you must decide whether to expose the culprit to the #official#, throw the barn open to the crowd, demand hush money, or put the storehouse to the torch.",
	"ticking_hostage.exchange": "At the appointed meeting ground outside #place#, you can pay the ransom, draw steel, or gamble on a clever ruse.",
	"rival_adventurer.outcome": "Either #rival# beats you to the prize and boasts of it in every tavern of #place#, or you finish first and settle the score between you.",
	"too_late_already.salvage": "The first blow has already fallen near #place#, yet what remains can still be saved if you act before dusk.",
	"old_debt_old_wound.choice": "Returning the lost keepsake or speaking an honest apology at the old graveside could lay both grievances to rest at once.",
	"love_across_lines.wedding_or_flight": "Bless their match and both families in #place# may yet share a feast table; force them to flee and both hearths will search the roads in grief.",
	"the_price_of_mercy.return": "The soul you spared remembers your face on the roads around #place#, whether in gratitude, relapse, or bitter reckoning.",
	"weather_turns.matter_answer": "The turning weather blocks the easy road to #place# — you must cross the flooded ford, cut through snowdrifts, douse the smouldering peat, or wait out the gale under cover.",
	"ambition_ladder.return_favour": "Once raised to higher standing in #place#, your patron will either remember your service with favour or conveniently forget who opened the door.",
	"the_informant.deal": "The informant asks a small favour in return for what they know — though whether their word holds true depends on how much honesty sits behind their smile.",
	"the_last_heir.choice": "With the hidden claimant found near #place#, you can proclaim their birthright, guard their quiet life in secret, or sell the truth to their rivals.",
	"siege_supply.ask": "Slip food, medicine, or urgent word past the cordon before the defenders of #place# break.",
	"siege_supply.inside": "Inside the walls of #place#, lean rations show on every face; every sack brought through buys the town another week.",
	"relic_chain.second_holder": "The next owner prizes the heirloom too dearly to part with it lightly — unless it was already pawned or laid to rest in the churchyard.",
	"contest_champion.result": "Win cleanly on the green at #place# and the crowd cheers your name; fall short and the champion buys the next round; get caught cheating and the stocks await.",
	"contest.result": "When the final bout ends at #place#, the judge awards the prize before the crowd — unless a rigged bout sends the culprit to the pillory.",
	"dawn_execution.cell_visit": "In the cold lock-up of #place#, #condemned# speaks with bitter defiance, quiet remorse, or a secret worth hearing before dawn.",
	"the_quiet_cult.choice": "By the standing stones outside #place#, you must decide whether to break up the rite, name the participants in town, steer them toward harmless ways, or step into the circle.",
	"body_snatcher.choice": "In the cellar at #place#, you can expose the physician, return the dead in silence, or broker a lawful arrangement through the #official#.",
	"gibbet_debt.choice": "At the crossroads outside #place#, you can settle the balance, cut down the dead under cover of dark, shame the creditor publicly, or petition the lord for mercy.",
}

var data: _QuestData
var world_seed: int = 1
var moot_sync_enabled: bool = true      # Set false ONLY for Gate Q2 negative control!
var shared_party_credit: bool = false   # Default false: actor-attributed resolution (non-acting subscribers become moot).

var _quests: Dictionary = {}            # quest_id: String -> materialized Quest Dictionary
var _situation_index: Dictionary = {}   # situation_id: int -> quest_id: String
var _slot_pending_seq: Dictionary = {}  # player_slot: int -> last submitted seq: int
var _slot_actor_names: Dictionary = {}  # player_slot: int -> last known actor name: String


func _init(quest_data: _QuestData = null, seed_val: int = 1) -> void:
	data = quest_data if quest_data != null else _QuestData.new()
	if not data.loaded:
		data.load_all()
	world_seed = seed_val


## Deterministic RNG seeded strictly from `(world_seed, situation_id, beat_idx, salt)`.
static func make_rng(w_seed: int, situation_id: int, beat_idx: int, salt: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	var s_lo := int(w_seed & 0x7FFFFFFF)
	var id_lo := int(situation_id & 0x7FFFFFFF)
	var id_hi := int((situation_id >> 31) & 0x7FFFFFFF)
	var h := _mix32(s_lo ^ 0x51535434)
	h = _mix32(h ^ id_lo)
	h = _mix32(h ^ id_hi)
	h = _mix32(h ^ ((beat_idx * 2654435761) & 0x7FFFFFFF))
	h = _mix32(h ^ (salt & 0x7FFFFFFF))
	var h2 := _mix32(h ^ 0x2F6E2B1)
	rng.seed = (h << 31) | h2
	return rng


static func _mix32(x: int) -> int:
	var v := x & 0x7FFFFFFF
	v = ((v ^ (v >> 16)) * 0x45D9F3B) & 0x7FFFFFFF
	v = ((v ^ (v >> 16)) * 0x45D9F3B) & 0x7FFFFFFF
	return (v ^ (v >> 16)) & 0x7FFFFFFF


static func format_calendar_tick(tick: int) -> String:
	return _ChronicleFormat.format_calendar_tick(tick)


static func compute_urgency_tier(state: String, stage: String, ticks_remaining: int, days_remaining: int, progress: float, urgency: float) -> String:
	if state != "active" or ticks_remaining <= 0 or stage == "due":
		return "expired"
	if stage == "crisis" or stage == "strike" or days_remaining <= 2 or urgency >= 0.72:
		return "critical"
	if stage == "boil" or progress >= 0.40 or urgency >= 0.45:
		return "pressing"
	return "calm"


func bind_world_seed(chronicle: Object) -> void:
	if chronicle != null and chronicle.has_method("get_seed"):
		world_seed = int(chronicle.get_seed())


## Synchronizes materialized Quests against live Chronicle Situations via `chronicle.view()`.
## Returns summary `{active_count, newly_materialized, newly_moot, newly_resolved, newly_failed}`.
func sync(chronicle: Object, quest_log: _PlayerQuestLog = null, settlement_id: int = 0) -> Dictionary:
	bind_world_seed(chronicle)
	var view: Object = chronicle.view()
	var tick: int = int(chronicle.get_tick())
	var ctx := _build_world_context(chronicle, view)

	var active_sits: Array = view.get_active_situations(settlement_id)
	var all_sits: Array = view.get_all_situations(settlement_id)

	var newly_materialized: Array[String] = []
	var newly_moot: Array[String] = []
	var newly_resolved: Array[String] = []
	var newly_failed: Array[String] = []

	# 1. Materialize / update all active Situations from view.get_active_situations()
	for sit_v in active_sits:
		if not (sit_v is Dictionary):
			continue
		var sit: Dictionary = sit_v
		var sit_kind := String(sit.get("kind_token", ""))
		if data.quest_kind_for_situation(sit_kind) == "":
			continue
		var sid := int(sit.get("id", 0))
		var qid := "q_%d" % sid
		var existing_q: Dictionary = _quests.get(qid, {})
		var is_new := existing_q.is_empty()
		var q := materialize_situation(sit, ctx, tick)
		if q.is_empty():
			continue
		if not is_new:
			_preserve_stable_ticks(q, existing_q)
		_quests[qid] = q
		_situation_index[sid] = qid
		if is_new:
			newly_materialized.append(qid)
		if quest_log != null:
			for slot_id: int in quest_log.slot_ids():
				quest_log.update_active_quest_snapshot(slot_id, q)

	# 2. Observe transitions to MOOT / RESOLVED / FAILED / CLOSED via view.get_all_situations()
	if moot_sync_enabled:
		for sit_v in all_sits:
			if not (sit_v is Dictionary):
				continue
			var sit: Dictionary = sit_v
			var sit_kind := String(sit.get("kind_token", ""))
			if data.quest_kind_for_situation(sit_kind) == "":
				continue
			var state_tok := String(sit.get("state_token", "open"))
			if state_tok == "open":
				continue
			var sid := int(sit.get("id", 0))
			var qid := "q_%d" % sid
			var existing_q: Dictionary = _quests.get(qid, {})
			var prev_state := String(existing_q.get("state", "")) if not existing_q.is_empty() else ""
			var q := materialize_situation(sit, ctx, tick)
			if q.is_empty():
				continue
			if not existing_q.is_empty():
				_preserve_stable_ticks(q, existing_q)
			var close_ev := int(sit.get("close_event", 0))
			var head_ev := close_ev if close_ev != 0 else int(sit.get("event", 0))
			var why_chain: Array = view.why(head_ev) if head_ev != 0 else sit.get("why", [])
			var why_events: Array = view.why_events(head_ev) if head_ev != 0 else []
			var is_worldline: bool = bool(view.worldline(head_ev)) if head_ev != 0 else bool(sit.get("player_linked", false))
			q["why"] = _copy_str_array(why_chain)
			q["why_events"] = why_events
			q["player_linked"] = is_worldline
			var cause_summary := _extract_cause_summary(why_chain, state_tok, sit_kind, String(q.get("settlement_name", "")))
			q["moot_cause"] = cause_summary if state_tok == "moot" else ""
			q["close_cause"] = cause_summary

			# Authoritative invariant closed_tick: never drift forward across subsequent sync() calls!
			var closed_tick := tick
			if prev_state != "" and prev_state != "active" and int(existing_q.get("closed_tick", -1)) >= 0:
				closed_tick = int(existing_q["closed_tick"])
			elif close_ev != 0 and not why_events.is_empty() and why_events[0] is Dictionary:
				closed_tick = int((why_events[0] as Dictionary).get("tick", tick))
			q["closed_tick"] = closed_tick

			var resolver_slot := -1
			var resolver_name := ""
			if is_worldline and state_tok == "resolved":
				var rinfo := _resolve_deed_actor_slot(chronicle, ctx, why_events)
				resolver_slot = int(rinfo.get("slot", -1))
				resolver_name = String(rinfo.get("name", ""))
			q["resolved_by_slot"] = resolver_slot

			_quests[qid] = q
			_situation_index[sid] = qid

			if prev_state == "active":
				var surfaces: Dictionary = q.get("surfaces", {})
				var surface_line := String(surfaces.get("giver_moot", "")) if state_tok == "moot" else String(surfaces.get("giver_thanks", ""))
				if state_tok == "moot":
					newly_moot.append(qid)
				elif state_tok == "resolved":
					newly_resolved.append(qid)
				else:
					newly_failed.append(qid)
				if quest_log != null:
					quest_log.record_transition_for_subscribers(
						qid, state_tok, closed_tick, cause_summary, surface_line, why_chain, is_worldline,
						resolver_slot, resolver_name, shared_party_credit, String(surfaces.get("giver_moot", ""))
					)

	return {
		"active_count": get_quests_by_state("active").size(),
		"total_count": _quests.size(),
		"newly_materialized": newly_materialized,
		"newly_moot": newly_moot,
		"newly_resolved": newly_resolved,
		"newly_failed": newly_failed,
	}


## Checks for any Quest still marked `"active"` locally whose authoritative Chronicle Situation is no longer open!
## Used to prove moot synchronization freshness and catch stale-quest bugs (Gate Q2 negative control).
func find_stale_active_quests(chronicle: Object) -> Array[Dictionary]:
	var view: Object = chronicle.view()
	var stale: Array[Dictionary] = []
	for qid in _sorted_quest_ids():
		var q: Dictionary = _quests[qid]
		if String(q.get("state", "")) != "active":
			continue
		var sid := int(q.get("situation_id", 0))
		var live: Dictionary = view.situation(sid)
		if live.is_empty():
			continue
		var live_state := String(live.get("state_token", "open"))
		if live_state != "open":
			stale.append({
				"quest_id": qid,
				"situation_id": sid,
				"local_state": "active",
				"chronicle_state": live_state,
			})
	return stale


## Materializes a single Chronicle Situation dictionary (live or test fixture) into a structured M4 Quest.
func materialize_situation(sit: Dictionary, ctx: Dictionary, current_tick: int) -> Dictionary:
	var sit_kind := String(sit.get("kind_token", ""))
	var qkind_id := data.quest_kind_for_situation(sit_kind)
	if qkind_id.is_empty():
		return {}

	var qk := data.get_quest_kind(qkind_id)
	var sk := data.get_situation_kind(sit_kind)
	var tq := data.get_quest_text(qkind_id)
	var ts := data.get_situation_text(sit_kind)
	if qk.is_empty() or sk.is_empty() or tq.is_empty() or ts.is_empty():
		return {}

	var sid := int(sit.get("id", 0))
	var qid := "q_%d" % sid
	var place_id := int(sit.get("place", 0))
	var state_tok := String(sit.get("state_token", "open"))
	var quest_state := "active" if state_tok == "open" else state_tok

	var rng_main := make_rng(world_seed, sid, 0, 1)
	var rng_text := make_rng(world_seed, sid, 1, 2)

	# Resolve real Chronicle entity names
	var setl_names: Dictionary = ctx.get("settlement_names", {})
	var setl_by_id: Dictionary = ctx.get("settlements_by_id", {})
	var notable_by_id: Dictionary = ctx.get("notables_by_id", {})
	var notables_by_setl: Dictionary = ctx.get("notables_by_settlement", {})
	var caravans_by_id: Dictionary = ctx.get("caravans_by_id", {})

	var place_name := String(setl_names.get(place_id, "Unknown Settlement"))
	var other_town := _pick_other_settlement(setl_names, place_id, rng_main)

	var wanting: Array[int] = _to_int_array(sit.get("wanting", []))
	var subjects: Array[int] = _to_int_array(sit.get("subjects", []))

	# Resolve Giver from Chronicle wanting actors or local settlement notables
	var giver_id: int = wanting[0] if not wanting.is_empty() else 0
	var giver_info: Dictionary = notable_by_id.get(giver_id, {})
	if giver_info.is_empty():
		var locals: Array = notables_by_setl.get(place_id, [])
		if not locals.is_empty():
			giver_info = locals[rng_main.randi_range(0, locals.size() - 1)]
			giver_id = int(giver_info.get("id", 0))
	var giver_name := String(giver_info.get("name", _pick_from(RIVAL_NAMES, rng_main)))
	var giver_role := String(giver_info.get("role", "official"))
	var giver_voice := _pick_giver_voice(qk, giver_role, rng_main)

	# Resolve Subjects
	var subject_names: Array[String] = []
	for sub_id: int in subjects:
		if notable_by_id.has(sub_id):
			subject_names.append(String((notable_by_id[sub_id] as Dictionary).get("name", "")))
		elif setl_names.has(sub_id):
			subject_names.append(String(setl_names[sub_id]))
		elif caravans_by_id.has(sub_id):
			subject_names.append("Caravan #%d" % (sub_id & 0xFFFFFFFF))
	var subj0 := subject_names[0] if subject_names.size() > 0 else _pick_local_notable_name(notables_by_setl, place_id, giver_id, rng_main, "Alden of " + place_name)
	var subj1 := subject_names[1] if subject_names.size() > 1 else _pick_local_notable_name(notables_by_setl, place_id, giver_id, rng_main, "Bram of " + place_name, subj0)

	# Caravan origin/destination resolution
	var origin_name := other_town
	var goal_name := place_name
	if sit_kind == "caravan_missing" and not subjects.is_empty() and caravans_by_id.has(subjects[0]):
		var car: Dictionary = caravans_by_id[subjects[0]]
		var orig_id := int(car.get("origin", car.get("home", 0)))
		var dest_id := int(car.get("destination", place_id))
		if setl_names.has(orig_id):
			origin_name = String(setl_names[orig_id])
		if setl_names.has(dest_id):
			goal_name = String(setl_names[dest_id])

	# Good / Tag resolution
	var subkind := int(sit.get("subkind", 0))
	var good_idx := clampi(subkind, 0, _QuestData.BASIC8_GOODS.size() - 1) if sit_kind in ["shortage", "caravan_missing"] else 0
	var good_theme_id: String = _QuestData.BASIC8_GOODS[good_idx]
	var good_tag := String(_QuestData.GOOD_TO_TAG.get(good_theme_id, "food"))
	var goods_by_tag: Dictionary = data.nouns.get("goods_by_tag", {})
	var good_pool: Array = goods_by_tag.get(good_tag, [good_theme_id])
	var good_name := good_theme_id if good_theme_id == "grain" else _pick_from(good_pool, rng_text)
	if good_name.is_empty():
		good_name = "grain"

	# Visible Clock computation (authoritative from Chronicle Situation!)
	var created_tick := int(sit.get("created", current_tick))
	var clock_start := int(sit.get("clock_start", created_tick))
	if clock_start <= 0:
		clock_start = created_tick
	var due_tick := int(sit.get("due", clock_start + 7 * TICKS_PER_DAY))
	var total_ticks := maxi(TICKS_PER_DAY, due_tick - clock_start)
	var ticks_remaining := maxi(0, int(sit.get("ticks_remaining", maxi(0, due_tick - current_tick))))
	var default_days := (ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY if ticks_remaining > 0 else 0
	var days_remaining := maxi(0, int(sit.get("days_remaining", default_days)))
	if ticks_remaining == 0:
		days_remaining = 0
	var elapsed_ticks := clampi(current_tick - clock_start, 0, total_ticks)
	var progress := clampf(float(elapsed_ticks) / float(total_ticks), 0.0, 1.0)
	if quest_state != "active":
		ticks_remaining = 0
		days_remaining = 0
		progress = 1.0
	var ladder_tok := String(sit.get("ladder_token", String((qk.get("clock", {}) as Dictionary).get("ladder", "standard"))))
	var stage_tok := String(sit.get("clock_stage_token", "simmer"))
	var strikes := int(sit.get("strikes", 0))
	var urgency := float(sit.get("urgency", 0.35))
	var urgency_tier := compute_urgency_tier(quest_state, stage_tok, ticks_remaining, days_remaining, progress, urgency)

	var clock_info := {
		"ticks_remaining": ticks_remaining,
		"days_remaining": days_remaining,
		"total_ticks": total_ticks,
		"elapsed_ticks": elapsed_ticks,
		"progress": progress,
		"clock_kind": ladder_tok,
		"stage": stage_tok,
		"strikes": strikes,
		"due_tick": due_tick,
		"due_day_label": format_calendar_tick(due_tick),
		"urgency": urgency,
		"urgency_tier": urgency_tier,
	}

	# Deterministic template selection from quest_kinds_m4[kind].templates
	var tpl_ids: Array = qk.get("templates", [])
	var template_id := String(tpl_ids[rng_main.randi_range(0, tpl_ids.size() - 1)]) if not tpl_ids.is_empty() else "lying_giver"
	var tpl := data.get_template(template_id)

	# Build complete token bindings (guarantees 0 unresolved #token# or {token} leaks)
	var roles_nouns: Dictionary = data.nouns.get("roles", {})
	var occ_nouns: Dictionary = data.nouns.get("threat_occupants", {})
	var occupant_name := ""
	if sit_kind == "threat" and subkind == 1:
		# Chronicle SK_THREAT subkind == 1 is specifically an AS_WOLF pack (situations.cpp:558).
		var mon_pool: Array = occ_nouns.get("MonsterTribe", ["wolves"])
		occupant_name = "wolves" if ("wolves" in mon_pool) else "a wolf pack"
	else:
		var occ_pool: Array = occ_nouns.get("BanditCompany", ["bandits"])
		occupant_name = _pick_from(occ_pool, rng_text)
	var official_name := _pick_from(roles_nouns.get("official", ["reeve"]), rng_text)
	var tavern_name := _pick_from(TAVERN_NAMES, rng_text)
	var rival_name := _pick_from(RIVAL_NAMES, rng_text)
	var cart_units: Dictionary = data.nouns.get("cart_unit", {})
	var cart_word := String(cart_units.get(good_tag, cart_units.get("default", "cartload")))
	var clock_words: Dictionary = data.nouns.get("clock_words", {})
	var stage_word_key := stage_tok if clock_words.has(stage_tok) else "simmer"
	var days_word := _pick_from(clock_words.get(stage_word_key, ["in a few days"]), rng_text)
	var tokens_pool: Array = data.nouns.get("tokens", ["a tin ring"])
	var item_token := _pick_from(tokens_pool, rng_text)
	var med_pool: Array = goods_by_tag.get("medicine", ["feverfew"])
	var med_name := _pick_from(med_pool, rng_text)
	var site_name := "%s Outskirts" % place_name if sit_kind == "threat" else place_name
	if sit_kind == "threat" and subkind == 1:
		site_name = "The Wolf Ridge above %s" % place_name

	var bindings := {
		"place": place_name,
		"good": good_name,
		"cart": cart_word,
		"cart_count": str(maxi(2, int(round(4.0 + urgency * 4.0)))),
		"official": official_name,
		"tavern": tavern_name,
		"occupant": occupant_name,
		"site": site_name,
		"giver": giver_name,
		"subject": subj0,
		"subject0": subj0,
		"subject1": subj1,
		"debtor": subj0,
		"creditor": subj1,
		"origin": origin_name,
		"goal": goal_name,
		"rival": rival_name,
		"due_day": _ChronicleFormat.format_due_day(due_tick),
		"days": days_word,
		"days_left": str(days_remaining),
		"stage": stage_tok,
		"wanting": giver_name,
		"item": item_token,
		"token": item_token,
		"building": "granary",
		"third": _pick_local_notable_name(notables_by_setl, place_id, giver_id, rng_text, "Factor Hal", subj0),
		"other_town": other_town,
		"culprit": subj1,
		"medicine": med_name,
		"symbol": "a knot of wheat bound in red thread",
		"hierophant": subj1,
		"condemned": subj0,
		"crime": "theft",
		"kin": giver_name,
		"outsiders": "the ridge-folk",
		"year": "Year %d" % (current_tick / TICKS_PER_YEAR),
		"agent": "the traveller",
		"solver": rival_name,
		"leader": subj1,
		"victim": subj0,
		"winner": subj0,
		"loser": subj1,
		"lover_a": subj0,
		"lover_b": subj1,
		"rite_site": "the standing stones",
		"cult": "the Sheaf-Wives",
		"anatomist": subj1,
		"accused": subj0,
		"judge": official_name,
		"prize": "silver",
	}

	# Render localized surface forms (giver + ambient + approaches + template beats + journal hints)
	var title_raw := _pick_from(tq.get("title", [qkind_id]), rng_text)
	var title_res := _QuestData.render_text(title_raw, bindings)
	var title_txt := _ChronicleFormat.capitalize_sentences(String(title_res["text"]))
	title_res["text"] = title_txt

	var obj_raw := ""
	var chosen_ov := ""
	if tq.has("objective"):
		obj_raw = String(tq["objective"])
	elif tq.has("objective_variants"):
		var ov: Dictionary = tq["objective_variants"]
		var okeys := ov.keys()
		okeys.sort()
		chosen_ov = String(okeys[rng_text.randi_range(0, okeys.size() - 1)]) if not okeys.is_empty() else ""
		obj_raw = String(ov.get(chosen_ov, ""))
	var obj_res := _QuestData.render_text(obj_raw, bindings)
	var obj_txt := _ChronicleFormat.capitalize_sentences(String(obj_res["text"]))
	if qkind_id == "end_feud":
		if chosen_ov == "win_for_A":
			obj_txt = _match_possessive_pronoun(obj_txt, subj0)
		elif chosen_ov == "win_for_B":
			obj_txt = _match_possessive_pronoun(obj_txt, subj1)
	obj_res["text"] = obj_txt
	bindings["objective"] = obj_txt

	var stances_map: Dictionary = data.text_kinds.get("stances", {})
	var stance_key := _stance_for_stage(stage_tok, quest_state)
	var stance_res := _QuestData.render_text(_pick_from(stances_map.get(stance_key, ["If you've a moment, there's a thing that wants doing."]), rng_text), bindings)
	stance_res["text"] = _ChronicleFormat.capitalize_sentences(String(stance_res["text"]))

	var offer_map: Dictionary = tq.get("offer", {})
	var offer_pool: Array = offer_map.get(giver_voice, [])
	if offer_pool.is_empty():
		var okeys := offer_map.keys()
		okeys.sort()
		if not okeys.is_empty():
			offer_pool = offer_map[okeys[0]]
	var offer_res := _QuestData.render_text(_pick_from(offer_pool, rng_text), bindings)
	offer_res["text"] = _ChronicleFormat.capitalize_sentences(String(offer_res["text"]))
	bindings["giver_quote"] = offer_res["text"]

	var thanks_res := _QuestData.render_text(_pick_from(tq.get("thanks", ["You have our thanks."]), rng_text), bindings)
	thanks_res["text"] = _ChronicleFormat.capitalize_sentences(String(thanks_res["text"]))
	var moot_res := _QuestData.render_text(_pick_from(tq.get("moot", ["Someone else handled it."]), rng_text), bindings)
	moot_res["text"] = _ChronicleFormat.capitalize_sentences(String(moot_res["text"]))
	bindings["outcome_line"] = thanks_res["text"]
	bindings["moot_line"] = moot_res["text"]
	bindings["fail_line"] = "The deadline passed in %s." % place_name

	# Ambient rumour (tier matches urgency/clock stage!) & ambient bark
	var rumour_map: Dictionary = ts.get("rumour", {})
	var rumour_tier := "high" if urgency_tier in ["critical", "expired"] else ("mid" if urgency_tier == "pressing" else "low")
	var rumour_pool: Array = rumour_map.get(rumour_tier, rumour_map.get("low", []))
	var rumour_res := _QuestData.render_text(_pick_from(rumour_pool, rng_text), bindings)
	rumour_res["text"] = _ChronicleFormat.capitalize_sentences(String(rumour_res["text"]))
	var bark_res := _QuestData.render_text(_pick_from(ts.get("bark", ["Times are hard."]), rng_text), bindings)
	bark_res["text"] = _ChronicleFormat.capitalize_sentences(String(bark_res["text"]))

	var notice_txt := ""
	if ts.has("notice"):
		notice_txt = _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(_pick_from(ts["notice"], rng_text), bindings)["text"]))
	elif ts.has("proclamation"):
		notice_txt = _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(_pick_from(ts["proclamation"], rng_text), bindings)["text"]))

	# Suggested approaches
	var rendered_approaches: Array[Dictionary] = []
	var app_text_map: Dictionary = tq.get("approaches", {})
	for sugg in qk.get("suggested", []):
		if not (sugg is Dictionary):
			continue
		var aid := String(sugg.get("approach", ""))
		var raw_pitch := String(app_text_map.get(aid, sugg.get("pitch", "")))
		var pitch_res := _QuestData.render_text(raw_pitch, bindings)
		rendered_approaches.append({
			"approach": aid,
			"pitch": _ChronicleFormat.capitalize_sentences(String(pitch_res["text"])),
			"stake": sugg.get("stake", {}),
		})

	# Render template beats strictly with diegetic prose (NEVER leak raw schema `doc` notes!).
	var beat_lines: Array[Dictionary] = []
	var tpl_text := data.get_template_text(template_id)
	var tpl_beats: Array = tpl.get("beats", [])
	for bi in tpl_beats.size():
		var b: Dictionary = tpl_beats[bi]
		var bid := String(b.get("id", "beat_%d" % bi))
		var rng_beat := make_rng(world_seed, sid, bi + 10, 7)
		var raw_bline := ""
		var is_diegetic := false
		if tpl_text.has(bid):
			var bv: Variant = tpl_text[bid]
			if bv is Array:
				raw_bline = _pick_from(bv, rng_beat)
				is_diegetic = not raw_bline.is_empty()
			elif bv is Dictionary:
				# Gore-tiered dict: use "low" default per GAME_PLAN §8 row 3
				var gpool: Variant = bv.get("low", bv.get("off", []))
				if gpool is Array:
					raw_bline = _pick_from(gpool, rng_beat)
					is_diegetic = not raw_bline.is_empty()
		if raw_bline.is_empty():
			var fb_key := "%s.%s" % [template_id, bid]
			raw_bline = String(FALLBACK_BEAT_PROSE.get(fb_key, "Word spreads through #place# as events unfold."))
			is_diegetic = true
		var b_res := _QuestData.render_text(raw_bline, bindings)
		var b_txt := _ChronicleFormat.capitalize_sentences(String(b_res["text"]))
		beat_lines.append({
			"beat_idx": bi,
			"id": bid,
			"trigger": String(b.get("trigger", "")),
			"text": b_txt,
			"diegetic": is_diegetic,
		})

	# Complications: activate deterministically when clock crosses midpoint / boil / crisis / strike or settlement unrest shifts!
	# Uses dedicated diegetic complication prose (never raw schema `doc`, never spliced with unrelated story-template dialogue).
	var setl_row: Dictionary = setl_by_id.get(place_id, {})
	var setl_stressed := bool(setl_row.get("famine", false)) or float(setl_row.get("unrest", 0.0)) >= 0.25 or int(setl_row.get("ruined", 0)) > 0
	var midpoint_crossed := (progress >= 0.40) or (stage_tok in ["boil", "crisis", "due", "strike"]) or (strikes >= 1) or setl_stressed
	var sk_comps: Array = sk.get("complications", [])
	var complications: Array[Dictionary] = []
	var active_complication: Dictionary = {}
	if not sk_comps.is_empty():
		var rng_comp := make_rng(world_seed, sid, 100, 13)
		var chosen_idx := rng_comp.randi_range(0, sk_comps.size() - 1)
		for ci in sk_comps.size():
			var comp_def: Dictionary = sk_comps[ci]
			var comp_kind := String(comp_def.get("kind", ""))
			var comp_when := String(comp_def.get("when", "boil"))
			var comp_key := "%s:%s" % [sit_kind, comp_kind]
			var comp_title := String(COMPLICATION_TITLES.get(comp_key, comp_kind.replace("_", " ").capitalize()))
			var comp_raw := String(COMPLICATION_PROSE.get(comp_key, "Fresh trouble stirs in #place# as conditions worsen."))
			var comp_rendered := _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(comp_raw, bindings)["text"]))
			var comp_active := midpoint_crossed and (ci == chosen_idx)
			var comp_entry := {
				"id": "%s_%s_%d" % [sit_kind, comp_kind, ci],
				"kind": comp_kind,
				"trigger_stage": comp_when,
				"beat_idx": ci + 1,
				"active": comp_active,
				"title": "%s (%s)" % [comp_title, comp_kind.replace("_", " ").capitalize()],
				"summary": comp_rendered,
				"beat_line": comp_rendered,
				"surfaced_tick": current_tick if comp_active else -1,
			}
			complications.append(comp_entry)
			if comp_active:
				active_complication = comp_entry

	# Journal hint forms
	var jmap: Dictionary = data.text_kinds.get("journal", {})
	var j_full := _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(String(jmap.get("hint_full", "#objective# (#place#)")), bindings)["text"]))
	var j_light := _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(String(jmap.get("hint_light", "#objective# (#place#)")), bindings)["text"]))
	var j_none := String(_QuestData.render_text(String(jmap.get("hint_none", "\"#giver_quote#\"")), bindings)["text"])

	var why_arr := _copy_str_array(sit.get("why", []))
	var quest := {
		"quest_id": qid,
		"situation_id": sid,
		"situation_kind": sit_kind,
		"quest_kind": qkind_id,
		"state": quest_state,
		"settlement_id": place_id,
		"settlement_name": place_name,
		"origin_name": origin_name,
		"goal_name": goal_name,
		"site_name": site_name,
		"giver_id": giver_id,
		"giver_name": giver_name,
		"giver_role": giver_role,
		"giver_voice": giver_voice,
		"subject_ids": subjects,
		"subject_names": subject_names,
		"good_index": good_idx,
		"good_theme_id": good_theme_id,
		"good_tag": good_tag,
		"good_name": good_name,
		"template_id": template_id,
		"is_dark": bool(tpl.get("_is_dark", false)),
		"clock": clock_info,
		"complications": complications,
		"active_complication": active_complication,
		"surfaces": {
			"title": title_res["text"],
			"objective": obj_res["text"],
			"giver_stance": stance_res["text"],
			"giver_offer": offer_res["text"],
			"giver_thanks": thanks_res["text"],
			"giver_moot": moot_res["text"],
			"ambient_rumour": rumour_res["text"],
			"ambient_bark": bark_res["text"],
			"notice": notice_txt,
			"approaches": rendered_approaches,
			"beat_lines": beat_lines,
			"journal_full": j_full,
			"journal_light": j_light,
			"journal_none": j_none,
		},
		"event": int(sit.get("event", 0)),
		"close_event": int(sit.get("close_event", 0)),
		"player_linked": bool(sit.get("player_linked", false)),
		"resolved_by_slot": -1,
		"why": why_arr,
		"why_events": [],
		"moot_cause": _extract_cause_summary(why_arr, state_tok, sit_kind, place_name) if quest_state == "moot" else "",
		"close_cause": _extract_cause_summary(why_arr, state_tok, sit_kind, place_name) if quest_state != "active" else "",
		"materialized_tick": current_tick,
		"closed_tick": -1,
	}
	return quest


# ------------------------------------------------------------------ Query Helpers
func get_quest(quest_id: String) -> Dictionary:
	return (_quests[quest_id] as Dictionary).duplicate(true) if _quests.has(quest_id) else {}


func get_quest_for_situation(situation_id: int) -> Dictionary:
	if not _situation_index.has(situation_id):
		return {}
	return get_quest(String(_situation_index[situation_id]))


func get_all_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for qid: String in _sorted_quest_ids():
		out.append((_quests[qid] as Dictionary).duplicate(true))
	return out


func get_quests_by_state(state: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for qid: String in _sorted_quest_ids():
		var q: Dictionary = _quests[qid]
		if String(q.get("state", "")) == state:
			out.append(q.duplicate(true))
	return out


func _sorted_quest_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in _quests.keys():
		ids.append(String(k))
	ids.sort()
	return ids


# ------------------------------------------------------------------ Deed Resolution Bridge (Per-Slot!)
func ensure_player_joined(chronicle: Object, player_slot: int, settlement_id: int, adopt_person: int = 0) -> Dictionary:
	if player_slot < 0:
		return {}
	var existing := _find_player_slot_row(chronicle, player_slot)
	if not existing.is_empty() and bool(existing.get("active", false)):
		return existing
	chronicle.player_join(player_slot, settlement_id, adopt_person)
	chronicle.run_to_tick(int(chronicle.get_tick()) + 2)
	return _find_player_slot_row(chronicle, player_slot)


func _find_player_slot_row(chronicle: Object, player_slot: int) -> Dictionary:
	for row in chronicle.players():
		if row is Dictionary and int(row.get("slot", -1)) == player_slot:
			return row
	return {}


func _next_seq_for_slot(chronicle: Object, player_slot: int, quest_log: _PlayerQuestLog = null) -> int:
	var row := _find_player_slot_row(chronicle, player_slot)
	var sim_last := int(row.get("last_client_seq", 0))
	var local_last := int(_slot_pending_seq.get(player_slot, 0))
	var seq := maxi(sim_last, local_last) + 1
	_slot_pending_seq[player_slot] = seq
	if quest_log != null:
		quest_log.allocate_seq(player_slot, seq - 1)
	return seq


func submit_deed_for_slot(chronicle: Object, player_slot: int, action: String, params: Dictionary, quest_log: _PlayerQuestLog = null) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "Invalid negative player slot %d" % player_slot}
	var row := _find_player_slot_row(chronicle, player_slot)
	if row.is_empty() or not bool(row.get("active", false)):
		return {"ok": false, "error": "Player slot %d is not active in Chronicle" % player_slot}
	var actor_id := int(row.get("person", 0))
	var seq := _next_seq_for_slot(chronicle, player_slot, quest_log)
	var deed := params.duplicate(true)
	deed["slot"] = player_slot
	deed["bubble_seq"] = seq
	deed["agent"] = actor_id
	deed["action"] = action
	if not deed.has("witnesses"):
		deed["witnesses"] = [actor_id]
	var ok: bool = bool(chronicle.submit_deed(deed))
	if ok:
		for n in chronicle.get_notables(0):
			if n is Dictionary and int(n.get("id", 0)) == actor_id:
				_slot_actor_names[player_slot] = String(n.get("name", ""))
				break
	return {
		"ok": ok,
		"slot": player_slot,
		"actor_id": actor_id,
		"seq": seq,
		"action": action,
		"deed": deed,
	}


func submit_command_for_slot(chronicle: Object, player_slot: int, op: int, args: PackedInt64Array, quest_log: _PlayerQuestLog = null) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "Invalid negative player slot %d" % player_slot}
	var row := _find_player_slot_row(chronicle, player_slot)
	if row.is_empty() or not bool(row.get("active", false)):
		return {"ok": false, "error": "Player slot %d is not active in Chronicle" % player_slot}
	var actor_id := int(row.get("person", 0))
	var seq := _next_seq_for_slot(chronicle, player_slot, quest_log)
	var ok: bool = bool(chronicle.submit(actor_id, player_slot, op, args, seq))
	return {"ok": ok, "slot": player_slot, "actor_id": actor_id, "seq": seq, "op": op}


func deed_deliver_goods(chronicle: Object, player_slot: int, settlement_id: int, good: String = "grain", amount: int = 4000, quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_DELIVER_GOODS", {
		"place": settlement_id,
		"target": settlement_id,
		"good": good,
		"amount": amount,
	}, quest_log)


func deed_burn_building(chronicle: Object, player_slot: int, settlement_id: int, good: String = "grain", pct: int = 90, building_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var tgt := building_id if building_id != 0 else settlement_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_BURN_BUILDING", {
		"place": settlement_id,
		"target": tgt,
		"good": good,
		"amount": pct,
	}, quest_log)


func deed_raid_caravan(chronicle: Object, player_slot: int, caravan_id: int, good: String = "grain", quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_RAID_CARAVAN", {
		"target": caravan_id,
		"good": good,
	}, quest_log)


func deed_escort_caravan(chronicle: Object, player_slot: int, caravan_id: int, quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_ESCORT_CARAVAN", {
		"target": caravan_id,
	}, quest_log)


func deed_kill_bandit_captain(chronicle: Object, player_slot: int, settlement_id: int, target_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if target_id != 0:
		params["target"] = target_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_KILL_BANDIT_CAPTAIN", params, quest_log)


func deed_mediate_feud(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_MEDIATE_FEUD", params, quest_log)


func deed_settle_debt(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_SETTLE_DEBT", params, quest_log)


func deed_rescue_missing(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_RESCUE_MISSING", params, quest_log)


# ------------------------------------------------------------------ Serialization
func to_dict() -> Dictionary:
	var q_out := {}
	for qid: String in _sorted_quest_ids():
		var q: Dictionary = (_quests[qid] as Dictionary).duplicate(true)
		q["situation_id"] = str(int(q.get("situation_id", 0)))
		q["settlement_id"] = str(int(q.get("settlement_id", 0)))
		q["giver_id"] = str(int(q.get("giver_id", 0)))
		q["event"] = str(int(q.get("event", 0)))
		q["close_event"] = str(int(q.get("close_event", 0)))
		var sub_strs: Array[String] = []
		for sid_v in q.get("subject_ids", []):
			sub_strs.append(str(int(sid_v)))
		q["subject_ids"] = sub_strs
		var we_out: Array = []
		for wev in q.get("why_events", []):
			if wev is Dictionary:
				var wd: Dictionary = (wev as Dictionary).duplicate(true)
				wd["id"] = str(int(wd.get("id", 0)))
				wd["place"] = str(int(wd.get("place", 0)))
				wd["kind_token"] = String(wd.get("kind_token", ""))
				var c_strs: Array[String] = []
				for cv in wd.get("causes", []):
					c_strs.append(str(int(cv)))
				wd["causes"] = c_strs
				we_out.append(wd)
		q["why_events"] = we_out
		q["closed_tick"] = int(q.get("closed_tick", -1))
		q["resolved_by_slot"] = int(q.get("resolved_by_slot", -1))
		q_out[qid] = q
	var seq_out := {}
	var skeys := _slot_pending_seq.keys()
	skeys.sort()
	for s in skeys:
		seq_out[str(s)] = int(_slot_pending_seq[s])
	var names_out := {}
	var nkeys := _slot_actor_names.keys()
	nkeys.sort()
	for s in nkeys:
		names_out[str(s)] = String(_slot_actor_names[s])
	return {
		"format": "realm-m4-quest-director",
		"version": 1,
		"world_seed": str(world_seed),
		"moot_sync_enabled": moot_sync_enabled,
		"shared_party_credit": shared_party_credit,
		"slot_pending_seq": seq_out,
		"slot_actor_names": names_out,
		"quests": q_out,
	}


func from_dict(d: Dictionary) -> bool:
	if String(d.get("format", "")) != "realm-m4-quest-director":
		return false
	var seq_raw: Variant = d.get("slot_pending_seq", {})
	if not (seq_raw is Dictionary):
		return false
	var q_raw: Variant = d.get("quests", {})
	if not (q_raw is Dictionary):
		return false
	var names_raw: Variant = d.get("slot_actor_names", {})
	if not (names_raw is Dictionary):
		return false

	var parsed_seq := {}
	for k in (seq_raw as Dictionary).keys():
		if not String(k).is_valid_int():
			return false
		parsed_seq[String(k).to_int()] = int(seq_raw[k])

	var parsed_names := {}
	for k in (names_raw as Dictionary).keys():
		if not String(k).is_valid_int():
			return false
		parsed_names[String(k).to_int()] = String(names_raw[k])

	var parsed_quests := {}
	var parsed_index := {}
	for qid in (q_raw as Dictionary).keys():
		var qv: Variant = q_raw[qid]
		if not (qv is Dictionary):
			return false
		var q: Dictionary = (qv as Dictionary).duplicate(true)
		q["situation_id"] = String(q.get("situation_id", "0")).to_int()
		q["settlement_id"] = String(q.get("settlement_id", "0")).to_int()
		q["giver_id"] = String(q.get("giver_id", "0")).to_int()
		q["good_index"] = int(q.get("good_index", 0))
		q["event"] = String(q.get("event", "0")).to_int()
		q["close_event"] = String(q.get("close_event", "0")).to_int()
		q["player_linked"] = bool(q.get("player_linked", false))
		q["is_dark"] = bool(q.get("is_dark", false))
		q["resolved_by_slot"] = int(q.get("resolved_by_slot", -1))
		q["materialized_tick"] = int(q.get("materialized_tick", 0))
		q["closed_tick"] = int(q.get("closed_tick", -1))

		var sub_ids: Array[int] = []
		if q.get("subject_ids") is Array:
			for sv in q["subject_ids"]:
				sub_ids.append(String(sv).to_int())
		q["subject_ids"] = sub_ids
		q["subject_names"] = _copy_str_array(q.get("subject_names", []))
		q["why"] = _copy_str_array(q.get("why", []))

		var we_in: Array = []
		if q.get("why_events") is Array:
			for wev in q["why_events"]:
				if not (wev is Dictionary):
					return false
				var wd: Dictionary = (wev as Dictionary).duplicate(true)
				wd["id"] = String(wd.get("id", "0")).to_int()
				wd["tick"] = int(wd.get("tick", 0))
				wd["kind"] = int(wd.get("kind", 0))
				wd["kind_token"] = StringName(String(wd.get("kind_token", "")))
				wd["deed_kind"] = int(wd.get("deed_kind", 0))
				wd["subkind"] = int(wd.get("subkind", 0))
				wd["place"] = String(wd.get("place", "0")).to_int()
				wd["player_involved"] = bool(wd.get("player_involved", false))
				var causes := PackedInt64Array()
				if wd.get("causes") is Array or wd.get("causes") is PackedInt64Array:
					for cv in wd["causes"]:
						causes.append(String(cv).to_int())
				wd["causes"] = causes
				we_in.append(wd)
		q["why_events"] = we_in

		if q.get("clock") is Dictionary:
			var cl: Dictionary = q["clock"]
			cl["ticks_remaining"] = maxi(0, int(cl.get("ticks_remaining", 0)))
			cl["days_remaining"] = maxi(0, int(cl.get("days_remaining", 0)))
			cl["total_ticks"] = int(cl.get("total_ticks", TICKS_PER_DAY))
			cl["elapsed_ticks"] = int(cl.get("elapsed_ticks", 0))
			cl["strikes"] = int(cl.get("strikes", 0))
			cl["due_tick"] = int(cl.get("due_tick", 0))
			cl["progress"] = float(cl.get("progress", 0.0))
			cl["urgency"] = float(cl.get("urgency", 0.0))

		if q.get("complications") is Array:
			var comps_clean: Array[Dictionary] = []
			for cv in q["complications"]:
				if not (cv is Dictionary):
					return false
				var cd: Dictionary = (cv as Dictionary).duplicate(true)
				cd["beat_idx"] = int(cd.get("beat_idx", 0))
				cd["surfaced_tick"] = int(cd.get("surfaced_tick", -1))
				cd["active"] = bool(cd.get("active", false))
				comps_clean.append(cd)
			q["complications"] = comps_clean

		if q.get("active_complication") is Dictionary and not (q["active_complication"] as Dictionary).is_empty():
			var ac: Dictionary = q["active_complication"]
			ac["beat_idx"] = int(ac.get("beat_idx", 0))
			ac["surfaced_tick"] = int(ac.get("surfaced_tick", -1))
			ac["active"] = bool(ac.get("active", false))

		if q.get("surfaces") is Dictionary:
			var surf: Dictionary = q["surfaces"]
			if surf.get("beat_lines") is Array:
				var bl_clean: Array[Dictionary] = []
				for bv in surf["beat_lines"]:
					if not (bv is Dictionary):
						return false
					var bd: Dictionary = (bv as Dictionary).duplicate(true)
					bd["beat_idx"] = int(bd.get("beat_idx", 0))
					bd["diegetic"] = bool(bd.get("diegetic", true))
					bl_clean.append(bd)
				surf["beat_lines"] = bl_clean

		parsed_quests[String(qid)] = q
		parsed_index[int(q["situation_id"])] = String(qid)

	world_seed = String(d.get("world_seed", "1")).to_int()
	moot_sync_enabled = bool(d.get("moot_sync_enabled", true))
	shared_party_credit = bool(d.get("shared_party_credit", false))
	_slot_pending_seq = parsed_seq
	_slot_actor_names = parsed_names
	_quests = parsed_quests
	_situation_index = parsed_index
	return true


# ------------------------------------------------------------------ Internals
func _build_world_context(chronicle: Object, view: Object) -> Dictionary:
	var setl_names := {}
	var setl_by_id := {}
	for s in chronicle.get_settlements():
		if s is Dictionary:
			var sid := int(s["id"])
			setl_names[sid] = String(s.get("name", "Settlement"))
			setl_by_id[sid] = s

	var notable_by_id := {}
	var notables_by_setl := {}
	for n in chronicle.get_notables(0):
		if n is Dictionary:
			var nid := int(n["id"])
			var res_id := int(n.get("residence", 0))
			notable_by_id[nid] = n
			if not notables_by_setl.has(res_id):
				notables_by_setl[res_id] = []
			(notables_by_setl[res_id] as Array).append(n)

	var caravans_by_id := {}
	for c in view.get_active_caravans():
		if c is Dictionary:
			caravans_by_id[int(c["id"])] = c

	return {
		"settlement_names": setl_names,
		"settlements_by_id": setl_by_id,
		"notables_by_id": notable_by_id,
		"notables_by_settlement": notables_by_setl,
		"caravans_by_id": caravans_by_id,
	}


func _resolve_deed_actor_slot(chronicle: Object, ctx: Dictionary, why_events: Array) -> Dictionary:
	var deed_text := ""
	for ev in why_events:
		if not (ev is Dictionary):
			continue
		var txt := String(ev.get("text", "")).strip_edges()
		if String(ev.get("kind_token", "")) == "deed" or txt.begins_with("DEED "):
			deed_text = txt
			break
	if deed_text.is_empty():
		return {"slot": -1, "name": ""}
	var parsed := _ChronicleFormat.parse_event_line(deed_text)
	var body := String(parsed.get("body", ""))
	var notable_by_id: Dictionary = ctx.get("notables_by_id", {})
	for row in chronicle.players():
		if not (row is Dictionary):
			continue
		var slot_id := int(row.get("slot", -1))
		var pid := int(row.get("person", 0))
		var pname := ""
		if notable_by_id.has(pid):
			pname = String((notable_by_id[pid] as Dictionary).get("name", ""))
		elif _slot_actor_names.has(slot_id):
			pname = String(_slot_actor_names[slot_id])
		if not pname.is_empty() and body.begins_with(pname + " "):
			return {"slot": slot_id, "name": pname}
	for sk in _slot_actor_names.keys():
		var nm := String(_slot_actor_names[sk])
		if not nm.is_empty() and body.begins_with(nm + " "):
			return {"slot": int(sk), "name": nm}
	return {"slot": -1, "name": ""}


static func _preserve_stable_ticks(q: Dictionary, existing_q: Dictionary) -> void:
	if existing_q.has("materialized_tick"):
		q["materialized_tick"] = int(existing_q["materialized_tick"])
	var prev_comp_ticks := {}
	for pc in existing_q.get("complications", []):
		if pc is Dictionary and int(pc.get("surfaced_tick", -1)) >= 0:
			prev_comp_ticks[String(pc.get("id", ""))] = int(pc["surfaced_tick"])
	var active_comp_ref: Dictionary = q.get("active_complication", {}) if q.get("active_complication") is Dictionary else {}
	for nc in q.get("complications", []):
		if nc is Dictionary:
			var cid := String(nc.get("id", ""))
			if bool(nc.get("active", false)) and prev_comp_ticks.has(cid):
				nc["surfaced_tick"] = int(prev_comp_ticks[cid])
				if not active_comp_ref.is_empty() and String(active_comp_ref.get("id", "")) == cid:
					active_comp_ref["surfaced_tick"] = int(prev_comp_ticks[cid])


static func _match_possessive_pronoun(text: String, person_name: String) -> String:
	var parts := person_name.strip_edges().split(" ")
	var first := String(parts[0]) if not parts.is_empty() else ""
	var pron := "theirs"
	if first in MALE_GIVEN_NAMES:
		pron = "his"
	elif first in FEMALE_GIVEN_NAMES:
		pron = "hers"
	var out := text
	out = out.replace("what is his.", "what is %s." % pron)
	out = out.replace("what is hers.", "what is %s." % pron)
	return out


static func _pick_from(arr: Variant, rng: RandomNumberGenerator) -> String:
	if arr is Array and not (arr as Array).is_empty():
		return String((arr as Array)[rng.randi_range(0, (arr as Array).size() - 1)])
	return ""


static func _pick_other_settlement(setl_names: Dictionary, exclude_id: int, rng: RandomNumberGenerator) -> String:
	var ids: Array[int] = []
	for k in setl_names.keys():
		if int(k) != exclude_id:
			ids.append(int(k))
	ids.sort()
	if ids.is_empty():
		return "a neighbouring town"
	return String(setl_names[ids[rng.randi_range(0, ids.size() - 1)]])


static func _pick_local_notable_name(notables_by_setl: Dictionary, place_id: int, exclude_id: int, rng: RandomNumberGenerator, fallback: String, exclude_name := "") -> String:
	var list: Array = notables_by_setl.get(place_id, [])
	var cands: Array[String] = []
	for n in list:
		if n is Dictionary and int(n.get("id", 0)) != exclude_id:
			var nm := String(n.get("name", ""))
			if not nm.is_empty() and nm != exclude_name:
				cands.append(nm)
	if cands.is_empty():
		return fallback
	return cands[rng.randi_range(0, cands.size() - 1)]


static func _pick_giver_voice(qk: Dictionary, giver_role: String, rng: RandomNumberGenerator) -> String:
	var givers: Array = qk.get("givers", [])
	for g in givers:
		if g is Dictionary:
			var flt: Dictionary = g.get("filter", {})
			var r: Variant = flt.get("role", "")
			if (r is String and r == giver_role) or (r is Array and giver_role in r):
				return String(g.get("voice", "duty"))
	if not givers.is_empty() and givers[0] is Dictionary:
		return String((givers[rng.randi_range(0, givers.size() - 1)] as Dictionary).get("voice", "duty"))
	return "duty"


static func _stance_for_stage(stage: String, quest_state: String) -> String:
	if quest_state != "active" or stage == "due":
		return "bitter_or_grieving"
	match stage:
		"hidden":
			return "guarded"
		"boil":
			return "pleading"
		"crisis":
			return "desperate"
		"strike":
			return "angry"
		_:
			return "calm_ask"


static func _extract_cause_summary(why_chain: Array, state_tok: String, sit_kind: String = "", place_name: String = "") -> String:
	# Skip index 0 (the situation's own close event) and skip self-referential "SITUATION ... opens" links!
	for i in range(1, why_chain.size()):
		var raw := String(why_chain[i]).strip_edges()
		if raw.is_empty():
			continue
		if raw.find("SITUATION ") != -1 and raw.find(" opens ") != -1:
			continue
		return _ChronicleFormat.format_why_line(raw)
	if state_tok == "moot":
		var where := " in %s" % place_name if not place_name.is_empty() else ""
		match sit_kind:
			"missing_person":
				return "Resolved organically%s — the missing person was found or returned home without player intervention" % where
			"shortage":
				return "Resolved organically%s — local trade or stores eased the shortage without player intervention" % where
			"threat":
				return "Resolved organically%s — the local watch or shifting conditions ended the threat without player intervention" % where
			"feud":
				return "Resolved organically%s — the feuding households settled or parted ways without player intervention" % where
			"debt":
				return "Resolved organically%s — the debt was cleared or forgiven without player intervention" % where
			"caravan_missing":
				return "Resolved organically%s — the overdue wagons reached safety without player intervention" % where
			_:
				return "Resolved organically%s without player intervention" % where
	if not why_chain.is_empty():
		var first := String(why_chain[0]).strip_edges()
		if not first.is_empty() and not (first.find("SITUATION ") != -1 and first.find(" opens ") != -1):
			return _ChronicleFormat.format_why_line(first)
	return "Closed organically (%s)" % state_tok


static func _to_int_array(v: Variant) -> Array[int]:
	var out: Array[int] = []
	if v is PackedInt64Array or v is Array:
		for x in v:
			var xi := int(x)
			if xi != 0:
				out.append(xi)
	return out


static func _copy_str_array(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(String(x))
	return out
