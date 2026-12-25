class_name QuestDirector
extends RefCounted
## M4 Quest Beat Engine & Live Chronicle Situation Director (integrated into game/).
## - Reads Chronicle strictly via `chronicle.view()` (ChronicleView) and read-only Chronicle getters.
## - Submits player actions strictly via `chronicle.submit_deed(...)` / `chronicle.submit(...)` keyed by `player_slot: int`.
## - Supports CommandOps `&"accept_quest"` via CommandBus, per-slot NoticeFeed surfacing, and SaveGame `QDIR` chunk persistence.
## - Deterministic: ZERO raw randi()/randf()/randomize()/RandomNumberGenerator; uses canonical RealmRng SplitMix64 streams.
## - Zero player singletons (`MULTIPLAYER_READY.md`).

const _QuestData = preload("res://quests/quest_data.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _QuestNames = preload("res://quests/quest_names.gd")  # tavern/rival/given names: theme data
const _ThemeData = preload("res://themes/theme_data.gd")
const _Rng = preload("res://core/rng.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")

const SCHEMA_VERSION := 1
const TICKS_PER_DAY := _ChronicleFormat.TICKS_PER_DAY
const TICKS_PER_MONTH := _ChronicleFormat.TICKS_PER_MONTH
const TICKS_PER_YEAR := _ChronicleFormat.TICKS_PER_YEAR


const DEED_ACTION_TO_NOTICE := {
	"DEED_BURN_BUILDING": "Arson",
	"DEED_DELIVER_GOODS": "Gift",
	"DEED_RAID_CARAVAN": "Theft",
	"DEED_ESCORT_CARAVAN": "Escort",
	"DEED_KILL_BANDIT_CAPTAIN": "Kill",
	"DEED_MEDIATE_FEUD": "Mediate",
	"DEED_SETTLE_DEBT": "Trade",
	"DEED_RESCUE_MISSING": "Rescue",
}

const SITUATION_DEFAULT_DEED := {
	"shortage": "Gift",
	"threat": "Kill",
	"caravan_missing": "Escort",
	"feud": "Mediate",
	"debt": "Trade",
	"missing_person": "Rescue",
}

## Stand-in complication titles/prose, fallback beat prose and fixed bindings are theme data:
## data/themes/<theme>/quests/director_prose.json, read through ThemeData (see _prose()).
const DIRECTOR_PROSE_REL := "quests/director_prose.json"
const BASE_REWARD_PAYOUT_KEY := "base_reward_coin"  # theme-lint: ok (canonical quest base payout save key)
const REWARD_PAYOUT_KEY := "reward_coin"  # theme-lint: ok (canonical quest reward payout save key)

var data: _QuestData
var world_seed: int = 1
var moot_sync_enabled: bool = true      # Set false ONLY for Gate Q2 negative control!
## WS4 living clock: true skips re-materializing a CLOSED Situation whose quest is already recorded in that same
## closed state (its why chain, closed tick and resolver never change again; only its clock's progress fields
## would be recomputed). Cuts sync() from ~250 ms to ~10 ms on a 2-year world. Default false: unchanged behaviour.
var skip_settled_closed: bool = false
var shared_party_credit: bool = false   # Default false: actor-attributed resolution (non-acting subscribers become moot).
var knob_reward_scale: float = 1.0      # schema: quests.reward_scale ([0.25, 3.0], default 1.0)
var knob_journal_hints: String = "light" # schema: quests.journal_hints ("off"/"none", "light", "full")
var knob_callback_rate: float = 1.0     # schema: quests.callback_rate ([0.0, 2.0], default 1.0)
var knob_lure_rate: float = 1.0         # schema: quests.lure_rate ([0.0, 2.0], default 1.0)
var notice_feed: _NoticeFeed = null     # Optional per-slot NoticeFeed sink

var _quests: Dictionary = {}            # quest_id: String -> materialized Quest Dictionary
var _quest_base_payouts: Dictionary = {} # quest_id: String -> int base reward payout (keeps default materialize_situation dict byte-exact)
var _situation_index: Dictionary = {}   # situation_id: int -> quest_id: String
var _slot_pending_seq: Dictionary = {}  # player_slot: int -> last submitted seq: int
var _slot_actor_names: Dictionary = {}  # player_slot: int -> last known actor name: String
var _last_command_results: Dictionary = {} # player_slot: int -> last CommandBus result Dictionary
var _last_sync_tick: int = 0
const OLD_HISTORY_TICKS := 360 * 1440      # a year of the Chronicle, in minutes


## One table of the active theme's director prose (shared; do not change it).
static func _prose(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _prose_q43(key)
	ValleyLife.QE("quest_director._prose", _qt)
	return _qr


static func _prose_q43(key: String) -> Dictionary:
	var v: Variant = _ThemeData.table(DIRECTOR_PROSE_REL).get(key, {})
	return v if v is Dictionary else {}


func _init(quest_data: _QuestData = null, seed_val: int = 1) -> void:
	data = quest_data if quest_data != null else _QuestData.new()
	if not data.loaded:
		data.load_all()
	world_seed = seed_val


func attach_notice_feed(feed: _NoticeFeed) -> void:
	var _qt := ValleyLife.QB()
	attach_notice_feed_q43(feed)
	ValleyLife.QE("quest_director.attach_notice_feed", _qt)


func attach_notice_feed_q43(feed: _NoticeFeed) -> void:
	notice_feed = feed


static func normalize_journal_hint_mode(raw: Variant, fallback: String = "light") -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = normalize_journal_hint_mode_q43(raw, fallback)
	ValleyLife.QE("quest_director.normalize_journal_hint_mode", _qt)
	return _qr


static func normalize_journal_hint_mode_q43(raw: Variant, fallback: String = "light") -> String:
	if raw is String or raw is StringName:
		var key := String(raw).strip_edges().to_lower()
		if key == "off" or key == "none":
			return "off"
		if key == "light" or key == "full":
			return key
	return fallback


func apply_knobs(overrides: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_knobs_q43(overrides)
	ValleyLife.QE("quest_director.apply_knobs", _qt)


func apply_knobs_q43(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("quests.reward_scale"):
		var rv: Variant = overrides["quests.reward_scale"]
		if (rv is int or rv is float) and not (rv is bool) and is_finite(float(rv)):
			knob_reward_scale = clampf(float(rv), 0.25, 3.0)
			for qid: String in _quests.keys():
				var q: Dictionary = _quests[qid]
				var bp := int(_quest_base_payouts.get(qid, q.get(BASE_REWARD_PAYOUT_KEY, 0)))
				if bp > 0:
					_quest_base_payouts[qid] = bp
					if is_equal_approx(knob_reward_scale, 1.0):
						q.erase(BASE_REWARD_PAYOUT_KEY)
						q.erase(REWARD_PAYOUT_KEY)
					else:
						q[BASE_REWARD_PAYOUT_KEY] = bp
						q[REWARD_PAYOUT_KEY] = scale_reward_coin(bp)
	if overrides.has("quests.journal_hints"):
		var norm := normalize_journal_hint_mode(overrides["quests.journal_hints"], "")
		if not norm.is_empty():
			knob_journal_hints = norm
			for qid: String in _quests.keys():
				var q: Dictionary = _quests[qid]
				if knob_journal_hints == "light":
					q.erase("journal_hint")
				else:
					q["journal_hint"] = format_quest_hint(q)
	if overrides.has("quests.callback_rate"):
		var cb_v: Variant = overrides["quests.callback_rate"]
		if (cb_v is int or cb_v is float) and not (cb_v is bool) and is_finite(float(cb_v)):
			knob_callback_rate = clampf(float(cb_v), 0.0, 2.0)
	if overrides.has("quests.lure_rate"):
		var lr_v: Variant = overrides["quests.lure_rate"]
		if (lr_v is int or lr_v is float) and not (lr_v is bool) and is_finite(float(lr_v)):
			knob_lure_rate = clampf(float(lr_v), 0.0, 2.0)


func should_trigger_callback(seed_key: int, tick: int, base_prob: float = 0.35) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = should_trigger_callback_q43(seed_key, tick, base_prob)
	ValleyLife.QE("quest_director.should_trigger_callback", _qt)
	return _qr


func should_trigger_callback_q43(seed_key: int, tick: int, base_prob: float = 0.35) -> bool:
	var rate := clampf(knob_callback_rate, 0.0, 2.0)
	if rate <= 0.0 or not is_finite(base_prob) or base_prob <= 0.0:
		return false
	var eff_prob := clampf(base_prob * rate, 0.0, 1.0)
	var roll := _Rng.draw_f01(world_seed, seed_key, _Rng.STREAM_QST_CALLBACK, tick, 0)
	return roll < eff_prob


func effective_lure_budget(base_lures: int = 2) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = effective_lure_budget_q43(base_lures)
	ValleyLife.QE("quest_director.effective_lure_budget", _qt)
	return _qr


func effective_lure_budget_q43(base_lures: int = 2) -> int:
	if base_lures <= 0:
		return 0
	var rate := clampf(knob_lure_rate, 0.0, 2.0)
	if rate <= 0.0:
		return 0
	if is_equal_approx(rate, 1.0):
		return base_lures
	return maxi(0, int(round(float(base_lures) * rate)))


func should_spawn_lure(seed_key: int, tick: int, base_prob: float = 0.30) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = should_spawn_lure_q43(seed_key, tick, base_prob)
	ValleyLife.QE("quest_director.should_spawn_lure", _qt)
	return _qr


func should_spawn_lure_q43(seed_key: int, tick: int, base_prob: float = 0.30) -> bool:
	var rate := clampf(knob_lure_rate, 0.0, 2.0)
	if rate <= 0.0 or not is_finite(base_prob) or base_prob <= 0.0:
		return false
	var eff_prob := clampf(base_prob * rate, 0.0, 1.0)
	var roll := _Rng.draw_f01(world_seed, seed_key, _Rng.STREAM_QST_DIRECTOR, tick, 1)
	return roll < eff_prob


func scale_reward_coin(base_coin: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = scale_reward_coin_q43(base_coin)
	ValleyLife.QE("quest_director.scale_reward_coin", _qt)
	return _qr


func scale_reward_coin_q43(base_coin: int) -> int:
	if base_coin <= 0:
		return 0
	if is_equal_approx(knob_reward_scale, 1.0):
		return base_coin
	return maxi(1, int(round(float(base_coin) * knob_reward_scale)))


func base_reward_coin_for(quest_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = base_reward_coin_for_q43(quest_id)
	ValleyLife.QE("quest_director.base_reward_coin_for", _qt)
	return _qr


func base_reward_coin_for_q43(quest_id: String) -> int:
	return int(_quest_base_payouts.get(quest_id, 0))


func reward_coin_for(quest_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = reward_coin_for_q43(quest_id)
	ValleyLife.QE("quest_director.reward_coin_for", _qt)
	return _qr


func reward_coin_for_q43(quest_id: String) -> int:
	var bp := int(_quest_base_payouts.get(quest_id, 0))
	if bp <= 0 and _quests.has(quest_id):
		bp = int((_quests[quest_id] as Dictionary).get(BASE_REWARD_PAYOUT_KEY, 0))
	return scale_reward_coin(bp)


func journal_hint_mode() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = journal_hint_mode_q43()
	ValleyLife.QE("quest_director.journal_hint_mode", _qt)
	return _qr


func journal_hint_mode_q43() -> String:
	return knob_journal_hints


func format_quest_hint(quest: Dictionary, mode_override: String = "") -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = format_quest_hint_q43(quest, mode_override)
	ValleyLife.QE("quest_director.format_quest_hint", _qt)
	return _qr


func format_quest_hint_q43(quest: Dictionary, mode_override: String = "") -> String:
	var mode := normalize_journal_hint_mode(mode_override, "") if not mode_override.is_empty() else knob_journal_hints
	if mode == "off" or quest.is_empty():
		return ""
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	if mode == "light":
		var j_light := String(surfaces.get("journal_light", "")).strip_edges()
		if not j_light.is_empty():
			return j_light
		var obj := String(surfaces.get("objective", quest.get("objective", ""))).strip_edges()
		var place := String(quest.get("settlement_name", "")).strip_edges()
		if not obj.is_empty() and not place.is_empty():
			return "%s (%s)" % [obj, place]
		return obj if not obj.is_empty() else place
	var parts: PackedStringArray = PackedStringArray()
	var j_full := String(surfaces.get("journal_full", "")).strip_edges()
	if not j_full.is_empty():
		parts.append(j_full)
	else:
		var obj := String(surfaces.get("objective", quest.get("objective", ""))).strip_edges()
		var place := String(quest.get("settlement_name", "")).strip_edges()
		var clk: Dictionary = quest.get("clock", {}) if quest.get("clock") is Dictionary else {}
		var stage := String(clk.get("stage", "")).strip_edges()
		var days := maxi(0, int(clk.get("days_remaining", quest.get("days_remaining", 0))))
		if not obj.is_empty():
			parts.append("%s (%s; %s: %d)" % [obj, place, stage, days] if not place.is_empty() else obj)
	var site := String(quest.get("site_name", "")).strip_edges()
	var setl := String(quest.get("settlement_name", "")).strip_edges()
	if not site.is_empty() and site != setl:
		parts.append(site)
	var giver := String(quest.get("giver_name", "")).strip_edges()
	if not giver.is_empty():
		parts.append(giver)
	var approaches: Variant = surfaces.get("approaches", [])
	if approaches is Array and not (approaches as Array).is_empty():
		var first_app: Variant = (approaches as Array)[0]
		if first_app is Dictionary:
			var pitch := String((first_app as Dictionary).get("pitch", "")).strip_edges()
			if not pitch.is_empty():
				parts.append(pitch)
	return " — ".join(parts)


## GameSession subsystem hooks (`QDIR`, mixed: shared section 255 + per-slot sections)
func save_chunk_tag() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = save_chunk_tag_q43()
	ValleyLife.QE("quest_director.save_chunk_tag", _qt)
	return _qr


func save_chunk_tag_q43() -> String:
	return "QDIR"


func save_chunk_scope() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = save_chunk_scope_q43()
	ValleyLife.QE("quest_director.save_chunk_scope", _qt)
	return _qr


func save_chunk_scope_q43() -> String:
	return "mixed"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var _qt := ValleyLife.QB()
	on_join_slot_q43(slot, _person_id, _tick)
	ValleyLife.QE("quest_director.on_join_slot", _qt)


func on_join_slot_q43(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	if slot >= 0 and not _slot_pending_seq.has(slot):
		_slot_pending_seq[slot] = 0


func on_leave_slot(_slot: int) -> void:
	var _qt := ValleyLife.QB()
	on_leave_slot_q43(_slot)
	ValleyLife.QE("quest_director.on_leave_slot", _qt)


func on_leave_slot_q43(_slot: int) -> void:
	pass


static func format_calendar_tick(tick: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = format_calendar_tick_q43(tick)
	ValleyLife.QE("quest_director.format_calendar_tick", _qt)
	return _qr


static func format_calendar_tick_q43(tick: int) -> String:
	return _ChronicleFormat.format_calendar_tick(tick)


static func compute_urgency_tier(state: String, stage: String, ticks_remaining: int, days_remaining: int, progress: float, urgency: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = compute_urgency_tier_q43(state, stage, ticks_remaining, days_remaining, progress, urgency)
	ValleyLife.QE("quest_director.compute_urgency_tier", _qt)
	return _qr


static func compute_urgency_tier_q43(state: String, stage: String, ticks_remaining: int, days_remaining: int, progress: float, urgency: float) -> String:
	if state != "active" or ticks_remaining <= 0 or stage == "due":
		return "expired"
	if stage == "crisis" or stage == "strike" or days_remaining <= 2 or urgency >= 0.72:
		return "critical"
	if stage == "boil" or progress >= 0.40 or urgency >= 0.45:
		return "pressing"
	return "calm"


func bind_world_seed(chronicle: Object) -> void:
	var _qt := ValleyLife.QB()
	bind_world_seed_q43(chronicle)
	ValleyLife.QE("quest_director.bind_world_seed", _qt)


func bind_world_seed_q43(chronicle: Object) -> void:
	if chronicle != null and chronicle.has_method("get_seed"):
		world_seed = int(chronicle.get_seed())


# ------------------------------------------------------------------ CommandOps / CommandBus Integration
## Builds a canonical `accept_quest` GameCommand validated against `CommandOps` (`req: ["quest"]`).
static func make_accept_quest_command(actor_id: int, slot: int, quest_id: String, client_seq: int = 0, extra_args: Dictionary = {}) -> GameCommand:
	var _qt := ValleyLife.QB()
	var _qr: GameCommand = make_accept_quest_command_q43(actor_id, slot, quest_id, client_seq, extra_args)
	ValleyLife.QE("quest_director.make_accept_quest_command", _qt)
	return _qr


static func make_accept_quest_command_q43(actor_id: int, slot: int, quest_id: String, client_seq: int = 0, extra_args: Dictionary = {}) -> GameCommand:
	var args := extra_args.duplicate(true)
	args["quest"] = quest_id
	return GameCommand.make(actor_id, &"accept_quest", args, slot, client_seq)


## Executes a quest-related `GameCommand` (currently `&"accept_quest"`) for `cmd.slot`.
func execute_command(cmd: GameCommand, quest_log: _PlayerQuestLog = null, tick: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = execute_command_q43(cmd, quest_log, tick)
	ValleyLife.QE("quest_director.execute_command", _qt)
	return _qr


func execute_command_q43(cmd: GameCommand, quest_log: _PlayerQuestLog = null, tick: int = -1) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null GameCommand"}
	var check_err := CommandOps.check_args(cmd.op, cmd.args)
	if check_err != "":
		return {"ok": false, "error": check_err}
	if cmd.op != &"accept_quest":
		return {"ok": false, "error": "unsupported quest command op '%s'" % String(cmd.op)}
	if cmd.slot < 0:
		return {"ok": false, "error": "accept_quest requires a valid player slot"}
	var qid := String(cmd.args.get("quest", ""))
	if qid.is_empty() or not _quests.has(qid):
		var err_res := {"ok": false, "error": "unknown quest '%s'" % qid, "slot": cmd.slot, "quest_id": qid}
		_last_command_results[cmd.slot] = err_res
		return err_res
	var q: Dictionary = _quests[qid]
	var use_tick := tick if tick >= 0 else _last_sync_tick
	var accepted := true
	if quest_log != null:
		accepted = quest_log.accept_quest(cmd.slot, q, use_tick)
	if not accepted:
		var fail_res := {"ok": false, "error": "quest '%s' cannot be accepted by slot %d" % [qid, cmd.slot], "slot": cmd.slot, "quest_id": qid}
		_last_command_results[cmd.slot] = fail_res
		return fail_res
	if notice_feed != null and (quest_log == null or quest_log.notice_feed != notice_feed):
		emit_quest_notice(cmd.slot, "offer", q, use_tick)
	var ok_res := {"ok": true, "error": "", "slot": cmd.slot, "actor_id": cmd.actor_id, "quest_id": qid, "client_seq": cmd.client_seq}
	_last_command_results[cmd.slot] = ok_res
	return ok_res


## Binds `&"accept_quest"` onto a `CommandBus` (installing/chaining `sim_sink` so live Chronicle's
## 5-arg `submit` is never miscalled with 4 args). Returns the handler Callable.
func bind_command_bus(bus: CommandBus, quest_log: _PlayerQuestLog = null, tick_provider: Callable = Callable()) -> Callable:
	var _qt := ValleyLife.QB()
	var _qr: Callable = bind_command_bus_q43(bus, quest_log, tick_provider)
	ValleyLife.QE("quest_director.bind_command_bus", _qt)
	return _qr


func bind_command_bus_q43(bus: CommandBus, quest_log: _PlayerQuestLog = null, tick_provider: Callable = Callable()) -> Callable:
	var prev_sink: Callable = bus.sim_sink
	var handler := func(cmd: GameCommand) -> void:
		if cmd.op == &"accept_quest":
			var use_tick := int(tick_provider.call()) if tick_provider.is_valid() else _last_sync_tick
			execute_command(cmd, quest_log, use_tick)
		elif prev_sink.is_valid():
			prev_sink.call(cmd)
	bus.sim_sink = handler
	return handler


func get_last_command_result(player_slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_last_command_result_q43(player_slot)
	ValleyLife.QE("quest_director.get_last_command_result", _qt)
	return _qr


func get_last_command_result_q43(player_slot: int) -> Dictionary:
	return (_last_command_results.get(int(player_slot), {}) as Dictionary).duplicate(true)


## Explicitly surfaces a quest offer into `notice_feed` for a single `player_slot`.
func offer_quest_to_slot(player_slot: int, quest_id: String, tick: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = offer_quest_to_slot_q43(player_slot, quest_id, tick)
	ValleyLife.QE("quest_director.offer_quest_to_slot", _qt)
	return _qr


func offer_quest_to_slot_q43(player_slot: int, quest_id: String, tick: int = -1) -> Dictionary:
	if player_slot < 0 or not _quests.has(quest_id):
		return {"ok": false, "routed": "unknown"}
	var use_tick := tick if tick >= 0 else _last_sync_tick
	return emit_quest_notice(player_slot, "offer", _quests[quest_id], use_tick)


## Emits a quest offer, stage escalation, completion, failure, or moot event into `notice_feed` for `player_slot`.
func emit_quest_notice(player_slot: int, notice_kind: String, quest: Dictionary, tick: int, extra: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = emit_quest_notice_q43(player_slot, notice_kind, quest, tick, extra)
	ValleyLife.QE("quest_director.emit_quest_notice", _qt)
	return _qr


func emit_quest_notice_q43(player_slot: int, notice_kind: String, quest: Dictionary, tick: int, extra: Dictionary = {}) -> Dictionary:
	if notice_feed == null or player_slot < 0 or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "detached"}
	var sit_kind := String(quest.get("situation_kind", ""))
	if sit_kind.is_empty():
		return {"ok": false, "routed": "unknown"}
	var setl_id := int(quest.get("settlement_id", 0))
	var close_ev := int(quest.get("close_event", 0))
	var ev_id := close_ev if close_ev != 0 else int(quest.get("event", int(quest.get("situation_id", 0))))
	var clock: Dictionary = quest.get("clock", {}) if quest.get("clock") is Dictionary else {}
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	var importance := clampf(float(extra.get("importance", clock.get("urgency", 0.5))), 0.05, 1.0)
	var base_ctx := {
		"event_id": ev_id,
		"settlement_id": setl_id,
		"player_settlement_id": setl_id,
		"in_settlement": true,
		"tick": tick,
		"now_ms": tick * 1000,
		"importance": importance,
		"player_caused": bool(extra.get("player_caused", quest.get("player_linked", false))),
	}

	match notice_kind:
		"offer", "accepted":
			var stage := _resolve_notice_stage(sit_kind, String(clock.get("stage", "simmer")))
			base_ctx["player_caused"] = false
			base_ctx["text"] = String(extra.get("text", surfaces.get("title", quest.get("quest_id", ""))))
			return notice_feed.push_situation(player_slot, sit_kind, stage, base_ctx)
		"stage_escalated":
			var stage := _resolve_notice_stage(sit_kind, String(extra.get("stage", clock.get("stage", "boil"))))
			var comp: Dictionary = quest.get("active_complication", {}) if quest.get("active_complication") is Dictionary else {}
			var default_txt := String(comp.get("summary", surfaces.get("ambient_rumour", surfaces.get("title", ""))))
			base_ctx["text"] = String(extra.get("text", default_txt))
			return notice_feed.push_situation(player_slot, sit_kind, stage, base_ctx)
		"completed":
			var deed_kind := String(extra.get("deed_kind", SITUATION_DEFAULT_DEED.get(sit_kind, "")))
			var txt := String(extra.get("text", surfaces.get("giver_thanks", quest.get("close_cause", ""))))
			var deed_res := {}
			if not deed_kind.is_empty() and not notice_feed.entry_for_deed(deed_kind).is_empty():
				var dctx := base_ctx.duplicate()
				dctx["is_actor"] = true
				dctx["witnessed"] = true
				dctx["target_alive"] = true
				dctx["acted_on"] = true
				dctx["succeeded"] = true
				dctx["discovered"] = true
				dctx["player_caused"] = true
				dctx["text"] = txt
				deed_res = notice_feed.push_deed(player_slot, deed_kind, dctx)
			var cctx := base_ctx.duplicate()
			cctx["text"] = txt
			var close_res := notice_feed.push_situation(player_slot, sit_kind, "closed", cctx)
			if not deed_res.is_empty() and String(deed_res.get("routed", "")) != "background":
				return deed_res
			return close_res
		"failed":
			var fail_stage := "due" if not notice_feed.entry_for_situation(sit_kind, "due").is_empty() else (
				"strike" if not notice_feed.entry_for_situation(sit_kind, "strike").is_empty() else "closed"
			)
			base_ctx["player_caused"] = false
			base_ctx["text"] = String(extra.get("text", quest.get("close_cause", "Deadline passed.")))
			return notice_feed.push_situation(player_slot, sit_kind, fail_stage, base_ctx)
		"moot":
			base_ctx["player_caused"] = false
			base_ctx["text"] = String(extra.get("text", surfaces.get("giver_moot", quest.get("moot_cause", ""))))
			return notice_feed.push_situation(player_slot, sit_kind, "closed", base_ctx)
		_:
			return {"ok": false, "routed": "unknown"}


func _resolve_notice_stage(sit_kind: String, preferred_stage: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resolve_notice_stage_q43(sit_kind, preferred_stage)
	ValleyLife.QE("quest_director._resolve_notice_stage", _qt)
	return _qr


func _resolve_notice_stage_q43(sit_kind: String, preferred_stage: String) -> String:
	if notice_feed == null:
		return preferred_stage
	if not notice_feed.entry_for_situation(sit_kind, preferred_stage).is_empty():
		return preferred_stage
	for fb: String in ["crisis", "strike", "boil", "simmer", "closed"]:
		if not notice_feed.entry_for_situation(sit_kind, fb).is_empty():
			return fb
	return "closed"


# ------------------------------------------------------------------ Live Chronicle Sync
## Synchronizes materialized Quests against live Chronicle Situations via `chronicle.view()`.
## Returns summary `{active_count, total_count, newly_materialized, newly_moot, newly_resolved, newly_failed, stage_escalations}`.
## `ctx`: world_context(), when one is at hand (a caller that syncs place by place builds it once).
func sync(chronicle: Object, quest_log: _PlayerQuestLog = null, settlement_id: int = 0, ctx: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sync_q43(chronicle, quest_log, settlement_id, ctx)
	ValleyLife.QE("quest_director.sync", _qt)
	return _qr


func sync_q43(chronicle: Object, quest_log: _PlayerQuestLog = null, settlement_id: int = 0, ctx: Dictionary = {}) -> Dictionary:
	bind_world_seed(chronicle)
	var view: Object = chronicle.view()
	var tick: int = int(chronicle.get_tick())
	_last_sync_tick = tick
	if ctx.is_empty():
		ctx = _build_world_context(chronicle, view)

	var active_sits: Array = view.get_active_situations(settlement_id)
	var all_sits: Array = view.get_all_situations(settlement_id)

	var newly_materialized: Array[String] = []
	var newly_moot: Array[String] = []
	var newly_resolved: Array[String] = []
	var newly_failed: Array[String] = []
	var stage_escalations: Array[Dictionary] = []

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
		var prev_stage := String((existing_q.get("clock", {}) as Dictionary).get("stage", "")) if not is_new else ""
		var q := materialize_situation(sit, ctx, tick)
		if q.is_empty():
			continue
		if not is_new:
			_preserve_stable_ticks(q, existing_q)
		_quests[qid] = q
		_situation_index[sid] = qid
		if is_new:
			newly_materialized.append(qid)
		var new_stage := String((q.get("clock", {}) as Dictionary).get("stage", ""))
		var stage_changed := (not is_new) and (not prev_stage.is_empty()) and (new_stage != prev_stage)
		if stage_changed:
			stage_escalations.append({"quest_id": qid, "from": prev_stage, "to": new_stage})
		if quest_log != null:
			for slot_id: int in quest_log.slot_ids():
				quest_log.update_active_quest_snapshot(slot_id, q)
				if stage_changed and notice_feed != null:
					var ent := quest_log.get_entry(slot_id, qid)
					if not ent.is_empty() and String(ent.get("status", "")) == "active":
						emit_quest_notice(slot_id, "stage_escalated", q, tick, {"stage": new_stage})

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
			if skip_settled_closed and prev_state != "" and prev_state != "active" and prev_state == state_tok:
				continue
			if existing_q.is_empty() and _is_old_history(sit, tick):
				continue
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
				var inferred_deed := String(SITUATION_DEFAULT_DEED.get(sit_kind, ""))
				if state_tok == "moot":
					newly_moot.append(qid)
				elif state_tok == "resolved":
					newly_resolved.append(qid)
				else:
					newly_failed.append(qid)
				if quest_log != null:
					var affected := quest_log.record_transition_for_subscribers(
						qid, state_tok, closed_tick, cause_summary, surface_line, why_chain, is_worldline,
						resolver_slot, resolver_name, shared_party_credit, String(surfaces.get("giver_moot", "")), inferred_deed
					)
					if notice_feed != null and quest_log.notice_feed != notice_feed:
						for affected_slot: int in affected:
							var ent := quest_log.get_entry(affected_slot, qid)
							var est := String(ent.get("status", ""))
							if est == "completed":
								emit_quest_notice(affected_slot, "completed", q, closed_tick, {"deed_kind": inferred_deed, "text": surface_line})
							elif est == "failed":
								emit_quest_notice(affected_slot, "failed", q, closed_tick, {"text": cause_summary})
							elif est == "moot":
								emit_quest_notice(affected_slot, "moot", q, closed_tick, {"text": String(ent.get("moot_line", surface_line))})

	return {
		"active_count": get_quests_by_state("active").size(),
		"total_count": _quests.size(),
		"newly_materialized": newly_materialized,
		"newly_moot": newly_moot,
		"newly_resolved": newly_resolved,
		"newly_failed": newly_failed,
		"stage_escalations": stage_escalations,
	}


## An affair the realm settled over a year ago, which no board here ever held and no player had a hand in, is history and not
## a quest. A world with a long prologue has thousands of them: worded into quests by one sync of the whole realm they were
## 41 MB of a save, and reading it back took all the memory there is (test_quest_old_history).
static func _is_old_history(sit: Dictionary, tick: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_old_history_q43(sit, tick)
	ValleyLife.QE("quest_director._is_old_history", _qt)
	return _qr


static func _is_old_history_q43(sit: Dictionary, tick: int) -> bool:
	if bool(sit.get("player_linked", false)):
		return false
	return maxi(int(sit.get("created", 0)), int(sit.get("due", 0))) < tick - OLD_HISTORY_TICKS


## Checks for any Quest still marked `"active"` locally whose authoritative Chronicle Situation is no longer open!
## Used to prove moot synchronization freshness and catch stale-quest bugs (Gate Q2 negative control).
func find_stale_active_quests(chronicle: Object) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = find_stale_active_quests_q43(chronicle)
	ValleyLife.QE("quest_director.find_stale_active_quests", _qt)
	return _qr


func find_stale_active_quests_q43(chronicle: Object) -> Array[Dictionary]:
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
## Uses canonical RealmRng SplitMix64 counter draws (ZERO RandomNumberGenerator / raw RNG).
func materialize_situation(sit: Dictionary, ctx: Dictionary, current_tick: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = materialize_situation_q43(sit, ctx, current_tick)
	ValleyLife.QE("quest_director.materialize_situation", _qt)
	return _qr


func materialize_situation_q43(sit: Dictionary, ctx: Dictionary, current_tick: int) -> Dictionary:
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

	# Resolve real Chronicle entity names
	var setl_names: Dictionary = ctx.get("settlement_names", {})
	var setl_by_id: Dictionary = ctx.get("settlements_by_id", {})
	var notable_by_id: Dictionary = ctx.get("notables_by_id", {})
	var notables_by_setl: Dictionary = ctx.get("notables_by_settlement", {})
	var caravans_by_id: Dictionary = ctx.get("caravans_by_id", {})

	var place_name := String(setl_names.get(place_id, "Unknown Settlement"))
	var other_town := _pick_other_settlement(setl_names, place_id, world_seed, sid, 1)

	var wanting: Array[int] = _to_int_array(sit.get("wanting", []))
	var subjects: Array[int] = _to_int_array(sit.get("subjects", []))

	# Resolve Giver from Chronicle wanting actors or local settlement notables
	var giver_id: int = wanting[0] if not wanting.is_empty() else 0
	var giver_info: Dictionary = notable_by_id.get(giver_id, {})
	if giver_info.is_empty():
		var locals: Array = notables_by_setl.get(place_id, [])
		if not locals.is_empty():
			var lidx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_BEAT, 2, 0, 0, locals.size() - 1)
			giver_info = locals[lidx]
			giver_id = int(giver_info.get("id", 0))
	var giver_name := String(giver_info.get("name", _pick_from(_QuestNames.rival_names(), world_seed, sid, _Rng.STREAM_QST_BEAT, 3)))
	var giver_role := String(giver_info.get("role", "official"))
	var giver_voice := _pick_giver_voice(qk, giver_role, world_seed, sid, 4)

	# Resolve Subjects
	var subject_names: Array[String] = []
	for sub_id: int in subjects:
		if notable_by_id.has(sub_id):
			subject_names.append(String((notable_by_id[sub_id] as Dictionary).get("name", "")))
		elif setl_names.has(sub_id):
			subject_names.append(String(setl_names[sub_id]))
		elif caravans_by_id.has(sub_id):
			subject_names.append("Caravan #%d" % (sub_id & 0xFFFFFFFF))
	var subj0 := subject_names[0] if subject_names.size() > 0 else _pick_local_notable_name(notables_by_setl, place_id, giver_id, world_seed, sid, 5, "Alden of " + place_name)
	var subj1 := subject_names[1] if subject_names.size() > 1 else _pick_local_notable_name(notables_by_setl, place_id, giver_id, world_seed, sid, 6, "Bram of " + place_name, subj0)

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
	var good_name := good_theme_id if good_theme_id == "grain" else _pick_from(good_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 10)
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

	# Deterministic template selection from quest_kinds_m4[kind].templates via RealmRng
	var tpl_ids: Array = qk.get("templates", [])
	var template_id := String(tpl_ids[_Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_BEAT, 7, 0, 0, tpl_ids.size() - 1)]) if not tpl_ids.is_empty() else "lying_giver"
	var tpl := data.get_template(template_id)

	# Build complete token bindings (guarantees 0 unresolved #token# or {token} leaks)
	var roles_nouns: Dictionary = data.nouns.get("roles", {})
	var occ_nouns: Dictionary = data.nouns.get("threat_occupants", {})
	var occupant_name := ""
	if sit_kind == "threat" and subkind == 1:
		var mon_pool: Array = occ_nouns.get("MonsterTribe", ["wolves"])
		occupant_name = "wolves" if ("wolves" in mon_pool) else "a wolf pack"
	else:
		var occ_pool: Array = occ_nouns.get("BanditCompany", ["bandits"])
		occupant_name = _pick_from(occ_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 11)
	var official_name := _pick_from(roles_nouns.get("official", _prose("bindings").get("official_fallback", ["elder"])), world_seed, sid, _Rng.STREAM_CNT_TEXT, 12)
	var tavern_name := _pick_from(_QuestNames.meeting_house_names(), world_seed, sid, _Rng.STREAM_CNT_TEXT, 13)
	var rival_name := _pick_from(_QuestNames.rival_names(), world_seed, sid, _Rng.STREAM_CNT_TEXT, 14)
	var cart_units: Dictionary = data.nouns.get("cart_unit", {})
	var cart_word := String(cart_units.get(good_tag, cart_units.get("default", "cartload")))
	var clock_words: Dictionary = data.nouns.get("clock_words", {})
	var stage_word_key := stage_tok if clock_words.has(stage_tok) else "simmer"
	var days_word := _pick_from(clock_words.get(stage_word_key, ["in a few days"]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 15)
	var tokens_pool: Array = data.nouns.get("tokens", ["a tin ring"])
	var item_token := _pick_from(tokens_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 16)
	var med_pool: Array = goods_by_tag.get("medicine", ["feverfew"])
	var med_name := _pick_from(med_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 17)
	var site_name := String(_prose("bindings").get("site_outskirts", "%s")) % place_name if sit_kind == "threat" else place_name
	if sit_kind == "threat" and subkind == 1:
		site_name = String(_prose("bindings").get("site_wolf_ridge", "%s")) % place_name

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
		"third": _pick_local_notable_name(notables_by_setl, place_id, giver_id, world_seed, sid, 18, "Factor Hal", subj0),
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
		"prize": String(_prose("bindings").get("prize", "")),
	}

	# Render localized surface forms
	var title_raw := _pick_from(tq.get("title", [qkind_id]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 20)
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
		chosen_ov = String(okeys[_Rng.draw_int_range(world_seed, sid, _Rng.STREAM_CNT_TEXT, 21, 0, 0, okeys.size() - 1)]) if not okeys.is_empty() else ""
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
	var stance_res := _QuestData.render_text(_pick_from(stances_map.get(stance_key, ["If you've a moment, there's a thing that wants doing."]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 22), bindings)
	stance_res["text"] = _ChronicleFormat.capitalize_sentences(String(stance_res["text"]))

	var offer_map: Dictionary = tq.get("offer", {})
	var offer_pool: Array = offer_map.get(giver_voice, [])
	if offer_pool.is_empty():
		var okeys := offer_map.keys()
		okeys.sort()
		if not okeys.is_empty():
			offer_pool = offer_map[okeys[0]]
	var offer_res := _QuestData.render_text(_pick_from(offer_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 23), bindings)
	offer_res["text"] = _ChronicleFormat.capitalize_sentences(String(offer_res["text"]))
	bindings["giver_quote"] = offer_res["text"]

	var thanks_res := _QuestData.render_text(_pick_from(tq.get("thanks", ["You have our thanks."]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 24), bindings)
	thanks_res["text"] = _ChronicleFormat.capitalize_sentences(String(thanks_res["text"]))
	var moot_res := _QuestData.render_text(_pick_from(tq.get("moot", ["Someone else handled it."]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 25), bindings)
	moot_res["text"] = _ChronicleFormat.capitalize_sentences(String(moot_res["text"]))
	bindings["outcome_line"] = thanks_res["text"]
	bindings["moot_line"] = moot_res["text"]
	bindings["fail_line"] = "The deadline passed in %s." % place_name

	# Ambient rumour (tier matches urgency/clock stage!) & ambient bark
	var rumour_map: Dictionary = ts.get("rumour", {})
	var rumour_tier := "high" if urgency_tier in ["critical", "expired"] else ("mid" if urgency_tier == "pressing" else "low")
	var rumour_pool: Array = rumour_map.get(rumour_tier, rumour_map.get("low", []))
	var rumour_res := _QuestData.render_text(_pick_from(rumour_pool, world_seed, sid, _Rng.STREAM_CNT_TEXT, 26), bindings)
	rumour_res["text"] = _ChronicleFormat.capitalize_sentences(String(rumour_res["text"]))
	var bark_res := _QuestData.render_text(_pick_from(ts.get("bark", ["Times are hard."]), world_seed, sid, _Rng.STREAM_CNT_TEXT, 27), bindings)
	bark_res["text"] = _ChronicleFormat.capitalize_sentences(String(bark_res["text"]))

	var notice_txt := ""
	if ts.has("notice"):
		notice_txt = _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(_pick_from(ts["notice"], world_seed, sid, _Rng.STREAM_CNT_TEXT, 28), bindings)["text"]))
	elif ts.has("proclamation"):
		notice_txt = _ChronicleFormat.capitalize_sentences(String(_QuestData.render_text(_pick_from(ts["proclamation"], world_seed, sid, _Rng.STREAM_CNT_TEXT, 29), bindings)["text"]))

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
		var raw_bline := ""
		var is_diegetic := false
		if tpl_text.has(bid):
			var bv: Variant = tpl_text[bid]
			if bv is Array:
				raw_bline = _pick_from(bv, world_seed, sid, _Rng.STREAM_QST_BEAT, 100 + bi)
				is_diegetic = not raw_bline.is_empty()
			elif bv is Dictionary:
				var gpool: Variant = bv.get("low", bv.get("off", []))
				if gpool is Array:
					raw_bline = _pick_from(gpool, world_seed, sid, _Rng.STREAM_QST_BEAT, 100 + bi)
					is_diegetic = not raw_bline.is_empty()
		if raw_bline.is_empty():
			var fb_key := "%s.%s" % [template_id, bid]
			raw_bline = String(_prose("fallback_beat_prose").get(fb_key, "Word spreads through #place# as events unfold."))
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
	var setl_row: Dictionary = setl_by_id.get(place_id, {})
	var setl_stressed := bool(setl_row.get("famine", false)) or float(setl_row.get("unrest", 0.0)) >= 0.25 or int(setl_row.get("ruined", 0)) > 0
	var midpoint_crossed := (progress >= 0.40) or (stage_tok in ["boil", "crisis", "due", "strike"]) or (strikes >= 1) or setl_stressed
	var sk_comps: Array = sk.get("complications", [])
	var complications: Array[Dictionary] = []
	var active_complication: Dictionary = {}
	if not sk_comps.is_empty():
		var chosen_idx := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_COMPLICATION, 300, 0, 0, sk_comps.size() - 1)
		for ci in sk_comps.size():
			var comp_def: Dictionary = sk_comps[ci]
			var comp_kind := String(comp_def.get("kind", ""))
			var comp_when := String(comp_def.get("when", "boil"))
			var comp_key := "%s:%s" % [sit_kind, comp_kind]
			var comp_title := String(_prose("complication_titles").get(comp_key, comp_kind.replace("_", " ").capitalize()))
			var comp_raw := String(_prose("complication_prose").get(comp_key, "Fresh trouble stirs in #place# as conditions worsen."))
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

	# Reward payout calculation scaled by quests.reward_scale (quest_kinds_m4.json reward_formula)
	var giver_wealth := maxi(50, int(giver_info.get("wealth", 250)))
	var stance_mult := 1.0
	match stance_key:
		"pleading":
			stance_mult = 1.25
		"desperate":
			stance_mult = 1.5
		"angry":
			stance_mult = 1.35
		_:
			stance_mult = 1.0
	var base_payout := clampi(int(round((1.0 + urgency) * stance_mult * float(giver_wealth) * 0.08)), 5, maxi(5, int(giver_wealth * 0.5)))
	var scaled_payout := scale_reward_coin(base_payout)

	var why_arr := _copy_str_array(sit.get("why", []))
	_quest_base_payouts[qid] = base_payout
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
	if not is_equal_approx(knob_reward_scale, 1.0):
		quest[BASE_REWARD_PAYOUT_KEY] = base_payout
		quest[REWARD_PAYOUT_KEY] = scaled_payout
	if knob_journal_hints != "light":
		quest["journal_hint"] = format_quest_hint(quest)
	return quest


# ------------------------------------------------------------------ Query Helpers
func get_quest(quest_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_quest_q43(quest_id)
	ValleyLife.QE("quest_director.get_quest", _qt)
	return _qr


func get_quest_q43(quest_id: String) -> Dictionary:
	return (_quests[quest_id] as Dictionary).duplicate(true) if _quests.has(quest_id) else {}


func get_quest_for_situation(situation_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_quest_for_situation_q43(situation_id)
	ValleyLife.QE("quest_director.get_quest_for_situation", _qt)
	return _qr


func get_quest_for_situation_q43(situation_id: int) -> Dictionary:
	if not _situation_index.has(situation_id):
		return {}
	return get_quest(String(_situation_index[situation_id]))


func get_all_quests() -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = get_all_quests_q43()
	ValleyLife.QE("quest_director.get_all_quests", _qt)
	return _qr


func get_all_quests_q43() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for qid: String in _sorted_quest_ids():
		out.append((_quests[qid] as Dictionary).duplicate(true))
	return out


func get_quests_by_state(state: String) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = get_quests_by_state_q43(state)
	ValleyLife.QE("quest_director.get_quests_by_state", _qt)
	return _qr


func get_quests_by_state_q43(state: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for qid: String in _sorted_quest_ids():
		var q: Dictionary = _quests[qid]
		if String(q.get("state", "")) == state:
			out.append(q.duplicate(true))
	return out


func _sorted_quest_ids() -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _sorted_quest_ids_q43()
	ValleyLife.QE("quest_director._sorted_quest_ids", _qt)
	return _qr


func _sorted_quest_ids_q43() -> Array[String]:
	var ids: Array[String] = []
	for k in _quests.keys():
		ids.append(String(k))
	ids.sort()
	return ids


# ------------------------------------------------------------------ Deed Resolution Bridge (Per-Slot!)
func ensure_player_joined(chronicle: Object, player_slot: int, settlement_id: int, adopt_person: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ensure_player_joined_q43(chronicle, player_slot, settlement_id, adopt_person)
	ValleyLife.QE("quest_director.ensure_player_joined", _qt)
	return _qr


func ensure_player_joined_q43(chronicle: Object, player_slot: int, settlement_id: int, adopt_person: int = 0) -> Dictionary:
	if player_slot < 0:
		return {}
	var existing := _find_player_slot_row(chronicle, player_slot)
	if not existing.is_empty() and bool(existing.get("active", false)):
		return existing
	chronicle.player_join(player_slot, settlement_id, adopt_person)
	chronicle.run_to_tick(int(chronicle.get_tick()) + 2)
	return _find_player_slot_row(chronicle, player_slot)


func ensure_player_joined_slots(chronicle: Object, slots: PlayerSlots, player_slot: int, settlement_id: int, adopt_person: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ensure_player_joined_slots_q43(chronicle, slots, player_slot, settlement_id, adopt_person)
	ValleyLife.QE("quest_director.ensure_player_joined_slots", _qt)
	return _qr


func ensure_player_joined_slots_q43(chronicle: Object, slots: PlayerSlots, player_slot: int, settlement_id: int, adopt_person: int = 0) -> Dictionary:
	var row := ensure_player_joined(chronicle, player_slot, settlement_id, adopt_person)
	if slots != null and not row.is_empty():
		var pid := int(row.get("person", 0))
		if not slots.is_active(player_slot):
			slots.join(pid, int(chronicle.get_tick()), player_slot)
	return row


func _find_player_slot_row(chronicle: Object, player_slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _find_player_slot_row_q43(chronicle, player_slot)
	ValleyLife.QE("quest_director._find_player_slot_row", _qt)
	return _qr


func _find_player_slot_row_q43(chronicle: Object, player_slot: int) -> Dictionary:
	for row in chronicle.players():
		if row is Dictionary and int(row.get("slot", -1)) == player_slot:
			return row
	return {}


func _next_seq_for_slot(chronicle: Object, player_slot: int, quest_log: _PlayerQuestLog = null) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _next_seq_for_slot_q43(chronicle, player_slot, quest_log)
	ValleyLife.QE("quest_director._next_seq_for_slot", _qt)
	return _qr


func _next_seq_for_slot_q43(chronicle: Object, player_slot: int, quest_log: _PlayerQuestLog = null) -> int:
	var row := _find_player_slot_row(chronicle, player_slot)
	var sim_last := int(row.get("last_client_seq", 0))
	var local_last := int(_slot_pending_seq.get(player_slot, 0))
	var seq := maxi(sim_last, local_last) + 1
	_slot_pending_seq[player_slot] = seq
	if quest_log != null:
		quest_log.allocate_seq(player_slot, seq - 1)
	return seq


func submit_deed_for_slot(chronicle: Object, player_slot: int, action: String, params: Dictionary, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = submit_deed_for_slot_q43(chronicle, player_slot, action, params, quest_log)
	ValleyLife.QE("quest_director.submit_deed_for_slot", _qt)
	return _qr


func submit_deed_for_slot_q43(chronicle: Object, player_slot: int, action: String, params: Dictionary, quest_log: _PlayerQuestLog = null) -> Dictionary:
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
		var mapped_deed := String(DEED_ACTION_TO_NOTICE.get(action, ""))
		if notice_feed != null and not mapped_deed.is_empty() and notice_feed.has_slot(player_slot):
			var tick := int(chronicle.get_tick())
			var setl_id := int(params.get("place", params.get("target", 0)))
			notice_feed.push_deed(player_slot, mapped_deed, {
				"event_id": (actor_id ^ seq),
				"settlement_id": setl_id,
				"player_settlement_id": setl_id,
				"in_settlement": true,
				"is_actor": true,
				"witnessed": true,
				"target_alive": true,
				"acted_on": true,
				"succeeded": true,
				"discovered": true,
				"tick": tick,
				"now_ms": tick * 1000,
				"importance": 0.8,
				"player_caused": true,
			})
	return {
		"ok": ok,
		"slot": player_slot,
		"actor_id": actor_id,
		"seq": seq,
		"action": action,
		"deed": deed,
	}


func submit_command_for_slot(chronicle: Object, player_slot: int, op: int, args: PackedInt64Array, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = submit_command_for_slot_q43(chronicle, player_slot, op, args, quest_log)
	ValleyLife.QE("quest_director.submit_command_for_slot", _qt)
	return _qr


func submit_command_for_slot_q43(chronicle: Object, player_slot: int, op: int, args: PackedInt64Array, quest_log: _PlayerQuestLog = null) -> Dictionary:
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_deliver_goods_q43(chronicle, player_slot, settlement_id, good, amount, quest_log)
	ValleyLife.QE("quest_director.deed_deliver_goods", _qt)
	return _qr


func deed_deliver_goods_q43(chronicle: Object, player_slot: int, settlement_id: int, good: String = "grain", amount: int = 4000, quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_DELIVER_GOODS", {
		"place": settlement_id,
		"target": settlement_id,
		"good": good,
		"amount": amount,
	}, quest_log)


func deed_burn_building(chronicle: Object, player_slot: int, settlement_id: int, good: String = "grain", pct: int = 90, building_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_burn_building_q43(chronicle, player_slot, settlement_id, good, pct, building_id, quest_log)
	ValleyLife.QE("quest_director.deed_burn_building", _qt)
	return _qr


func deed_burn_building_q43(chronicle: Object, player_slot: int, settlement_id: int, good: String = "grain", pct: int = 90, building_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var tgt := building_id if building_id != 0 else settlement_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_BURN_BUILDING", {
		"place": settlement_id,
		"target": tgt,
		"good": good,
		"amount": pct,
	}, quest_log)


func deed_raid_caravan(chronicle: Object, player_slot: int, caravan_id: int, good: String = "grain", quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_raid_caravan_q43(chronicle, player_slot, caravan_id, good, quest_log)
	ValleyLife.QE("quest_director.deed_raid_caravan", _qt)
	return _qr


func deed_raid_caravan_q43(chronicle: Object, player_slot: int, caravan_id: int, good: String = "grain", quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_RAID_CARAVAN", {
		"target": caravan_id,
		"good": good,
	}, quest_log)


func deed_escort_caravan(chronicle: Object, player_slot: int, caravan_id: int, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_escort_caravan_q43(chronicle, player_slot, caravan_id, quest_log)
	ValleyLife.QE("quest_director.deed_escort_caravan", _qt)
	return _qr


func deed_escort_caravan_q43(chronicle: Object, player_slot: int, caravan_id: int, quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_ESCORT_CARAVAN", {
		"target": caravan_id,
	}, quest_log)


func deed_kill_bandit_captain(chronicle: Object, player_slot: int, settlement_id: int, target_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_kill_bandit_captain_q43(chronicle, player_slot, settlement_id, target_id, quest_log)
	ValleyLife.QE("quest_director.deed_kill_bandit_captain", _qt)
	return _qr


func deed_kill_bandit_captain_q43(chronicle: Object, player_slot: int, settlement_id: int, target_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if target_id != 0:
		params["target"] = target_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_KILL_BANDIT_CAPTAIN", params, quest_log)


## The den that hunts round the settlement is emptied (chronicle/src/lairs.cpp): it is empty in the history too, and the
## need that names its beasts is answered.
func deed_clear_lair(chronicle: Object, player_slot: int, settlement_id: int, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_clear_lair_q43(chronicle, player_slot, settlement_id, quest_log)
	ValleyLife.QE("quest_director.deed_clear_lair", _qt)
	return _qr


func deed_clear_lair_q43(chronicle: Object, player_slot: int, settlement_id: int, quest_log: _PlayerQuestLog = null) -> Dictionary:
	return submit_deed_for_slot(chronicle, player_slot, "DEED_CLEAR_LAIR", {"place": settlement_id}, quest_log)


func deed_mediate_feud(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_mediate_feud_q43(chronicle, player_slot, settlement_id, sit_id, quest_log)
	ValleyLife.QE("quest_director.deed_mediate_feud", _qt)
	return _qr


func deed_mediate_feud_q43(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_MEDIATE_FEUD", params, quest_log)


func deed_settle_debt(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_settle_debt_q43(chronicle, player_slot, settlement_id, sit_id, quest_log)
	ValleyLife.QE("quest_director.deed_settle_debt", _qt)
	return _qr


func deed_settle_debt_q43(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_SETTLE_DEBT", params, quest_log)


func deed_rescue_missing(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = deed_rescue_missing_q43(chronicle, player_slot, settlement_id, sit_id, quest_log)
	ValleyLife.QE("quest_director.deed_rescue_missing", _qt)
	return _qr


func deed_rescue_missing_q43(chronicle: Object, player_slot: int, settlement_id: int, sit_id: int = 0, quest_log: _PlayerQuestLog = null) -> Dictionary:
	var params := {"place": settlement_id}
	if sit_id != 0:
		params["target"] = sit_id
	return submit_deed_for_slot(chronicle, player_slot, "DEED_RESCUE_MISSING", params, quest_log)


# ------------------------------------------------------------------ SaveGame Envelope Persistence (QDIR)
## Lossless `$i64` JSON-safe Dictionary for full QuestDirector state (ZERO var_to_bytes / store_var).
func to_save_dict() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = to_save_dict_q43()
	ValleyLife.QE("quest_director.to_save_dict", _qt)
	return _qr


func to_save_dict_q43() -> Dictionary:
	return _held_save_dict(true) if _Rng.holding() else _Rng.encode_json_safe(_build_raw_save_dict(true), false)


## Restores QuestDirector from a `to_save_dict()` payload (no-op on error; see `from_save_dict_checked`).
func from_save_dict(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	from_save_dict_q43(d)
	ValleyLife.QE("quest_director.from_save_dict", _qt)


func from_save_dict_q43(d: Dictionary) -> void:
	from_save_dict_checked(d)


func from_save_dict_checked(data_in: Variant) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = from_save_dict_checked_q43(data_in)
	ValleyLife.QE("quest_director.from_save_dict_checked", _qt)
	return _qr


func from_save_dict_checked_q43(data_in: Variant) -> Dictionary:
	return _load_raw_save_dict(data_in, true)


## `GameSession` `QDIR` section 255 (shared world-side QuestDirector state).
func save_shared_dict() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = save_shared_dict_q43()
	ValleyLife.QE("quest_director.save_shared_dict", _qt)
	return _qr


func save_shared_dict_q43() -> Dictionary:
	return _held_save_dict(false) if _Rng.holding() else _Rng.encode_json_safe(_build_raw_save_dict(false), false)


func load_shared_dict(d: Variant) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_shared_dict_q43(d)
	ValleyLife.QE("quest_director.load_shared_dict", _qt)
	return _qr


func load_shared_dict_q43(d: Variant) -> Dictionary:
	return _load_raw_save_dict(d, false)


## Unified SaveGame / GameSession adapter:
##   - `to_dict(slot)` -> per-slot section for `QDIR`
##   - `to_dict()`     -> full `$i64`-safe dictionary
func to_dict(player_slot: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = to_dict_q43(player_slot)
	ValleyLife.QE("quest_director.to_dict", _qt)
	return _qr


func to_dict_q43(player_slot: int = -1) -> Dictionary:
	if player_slot >= 0:
		return _Rng.encode_json_safe({
			"schema_version": SCHEMA_VERSION,
			"slot_pending_seq": int(_slot_pending_seq.get(player_slot, 0)),
			"slot_actor_name": String(_slot_actor_names.get(player_slot, "")),
		}, false)
	return to_save_dict()


## Unified SaveGame / GameSession adapter:
##   - `from_dict(slot: int, d: Dictionary)` -> returns `{ok, error}` (called by GameSession)
##   - `from_dict(d: Dictionary)`            -> returns `bool` (backwards-compatible with M4 callers)
func from_dict(arg1: Variant, arg2: Variant = null) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = from_dict_q43(arg1, arg2)
	ValleyLife.QE("quest_director.from_dict", _qt)
	return _qr


func from_dict_q43(arg1: Variant, arg2: Variant = null) -> Variant:
	if arg1 is int and not (arg1 is bool) and arg2 != null:
		var slot := int(arg1)
		if slot < 0 or not (arg2 is Dictionary):
			return {"ok": false, "error": "invalid QDIR slot payload"}
		var sd: Dictionary = arg2
		var pseq := _parse_int64(sd.get("slot_pending_seq", 0))
		if not bool(pseq["ok"]):
			return {"ok": false, "error": "invalid slot_pending_seq"}
		_slot_pending_seq[slot] = int(pseq["value"])
		var nm := String(sd.get("slot_actor_name", ""))
		if not nm.is_empty():
			_slot_actor_names[slot] = nm
		else:
			_slot_actor_names.erase(slot)
		return {"ok": true, "error": ""}
	var res := from_save_dict_checked(arg1)
	return bool(res["ok"])


func _build_raw_save_dict(include_slots: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _build_raw_save_dict_q43(include_slots)
	ValleyLife.QE("quest_director._build_raw_save_dict", _qt)
	return _qr


func _build_raw_save_dict_q43(include_slots: bool) -> Dictionary:
	var q_out: Dictionary = {}
	for qid: String in _sorted_quest_ids():
		var q: Dictionary = (_quests[qid] as Dictionary).duplicate(true)
		_saved_form(q)
		q_out[qid] = q
	return _around_quests(q_out, include_slots)


## A quest's numbers and lists as they are saved. Also run by whoever writes a save behind play, on a worker: all typed.
static func _saved_form(q: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_saved_form_q43(q)
	ValleyLife.QE("quest_director._saved_form", _qt)


static func _saved_form_q43(q: Dictionary) -> void:
	q["situation_id"] = int(q.get("situation_id", 0))
	q["settlement_id"] = int(q.get("settlement_id", 0))
	q["giver_id"] = int(q.get("giver_id", 0))
	q["event"] = int(q.get("event", 0))
	q["close_event"] = int(q.get("close_event", 0))
	var sub_ints: Array = []
	for sid_v in q.get("subject_ids", []):
		sub_ints.append(int(sid_v))
	q["subject_ids"] = sub_ints
	var we_out: Array = []
	for wev in q.get("why_events", []):
		if wev is Dictionary:
			var wd: Dictionary = (wev as Dictionary).duplicate(true)
			wd["id"] = int(wd.get("id", 0))
			wd["place"] = int(wd.get("place", 0))
			wd["kind_token"] = String(wd.get("kind_token", ""))
			var c_ints: Array = []
			for cv in wd.get("causes", []):
				c_ints.append(int(cv))
			wd["causes"] = c_ints
			we_out.append(wd)
	q["why_events"] = we_out
	q["closed_tick"] = int(q.get("closed_tick", -1))
	q["resolved_by_slot"] = int(q.get("resolved_by_slot", -1))
	if q.has(BASE_REWARD_PAYOUT_KEY):
		q[BASE_REWARD_PAYOUT_KEY] = int(q[BASE_REWARD_PAYOUT_KEY])
	if q.has(REWARD_PAYOUT_KEY):
		q[REWARD_PAYOUT_KEY] = int(q[REWARD_PAYOUT_KEY])


## P1 perf: the same while a save is taken: the quests copied in one piece, put in their saved form where they are written.
func _held_save_dict(include_slots: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _held_save_dict_q43(include_slots)
	ValleyLife.QE("quest_director._held_save_dict", _qt)
	return _qr


func _held_save_dict_q43(include_slots: bool) -> Dictionary:
	return _Rng.hold(_around_quests(_quests.duplicate(true), include_slots), QuestDirector._saved_forms)


static func _saved_forms(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_saved_forms_q43(d)
	ValleyLife.QE("quest_director._saved_forms", _qt)


static func _saved_forms_q43(d: Dictionary) -> void:
	var quests: Dictionary = d["quests"]
	for q: Dictionary in quests.values():
		_saved_form(q)


func _around_quests(q_out: Dictionary, include_slots: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _around_quests_q43(q_out, include_slots)
	ValleyLife.QE("quest_director._around_quests", _qt)
	return _qr


func _around_quests_q43(q_out: Dictionary, include_slots: bool) -> Dictionary:
	var out := {
		"format": "realm-m4-quest-director",
		"schema_version": SCHEMA_VERSION,
		"version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"moot_sync_enabled": moot_sync_enabled,
		"shared_party_credit": shared_party_credit,
		"knob_reward_scale": knob_reward_scale,
		"knob_journal_hints": knob_journal_hints,
		"knob_callback_rate": knob_callback_rate,
		"knob_lure_rate": knob_lure_rate,
		"last_sync_tick": _last_sync_tick,
		"quests": q_out,
	}
	if include_slots:
		var seq_out: Dictionary = {}
		var skeys := _slot_pending_seq.keys()
		skeys.sort()
		for s in skeys:
			seq_out[str(s)] = int(_slot_pending_seq[s])
		var names_out: Dictionary = {}
		var nkeys := _slot_actor_names.keys()
		nkeys.sort()
		for s in nkeys:
			names_out[str(s)] = String(_slot_actor_names[s])
		out["slot_pending_seq"] = seq_out
		out["slot_actor_names"] = names_out
	return out


func _load_raw_save_dict(data_in: Variant, restore_slots: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _load_raw_save_dict_q43(data_in, restore_slots)
	ValleyLife.QE("quest_director._load_raw_save_dict", _qt)
	return _qr


func _load_raw_save_dict_q43(data_in: Variant, restore_slots: bool) -> Dictionary:
	if not (data_in is Dictionary):
		return {"ok": false, "error": "quest_director snapshot must be a Dictionary"}
	var d: Dictionary = data_in
	var fmt := String(d.get("format", ""))
	if fmt != "realm-m4-quest-director" and fmt != "realm-quest-director":
		return {"ok": false, "error": "unsupported quest_director format '%s'" % fmt}
	var q_raw: Variant = d.get("quests", null)
	if not (q_raw is Dictionary):
		return {"ok": false, "error": "quest_director missing quests Dictionary"}

	var seed_p := _parse_int64(d.get("world_seed", 1))
	if not bool(seed_p["ok"]):
		return {"ok": false, "error": "invalid world_seed"}
	var sync_tick_p := _parse_int64(d.get("last_sync_tick", 0))
	if not bool(sync_tick_p["ok"]):
		return {"ok": false, "error": "invalid last_sync_tick"}

	var parsed_seq: Dictionary = {}
	var parsed_names: Dictionary = {}
	if restore_slots:
		var seq_raw: Variant = d.get("slot_pending_seq", {})
		if not (seq_raw is Dictionary):
			return {"ok": false, "error": "invalid slot_pending_seq"}
		for k in (seq_raw as Dictionary).keys():
			if not String(k).is_valid_int():
				return {"ok": false, "error": "non-integer slot_pending_seq key"}
			var sp := _parse_int64((seq_raw as Dictionary)[k])
			if not bool(sp["ok"]):
				return {"ok": false, "error": "invalid slot_pending_seq value"}
			parsed_seq[String(k).to_int()] = int(sp["value"])

		var names_raw: Variant = d.get("slot_actor_names", {})
		if not (names_raw is Dictionary):
			return {"ok": false, "error": "invalid slot_actor_names"}
		for k in (names_raw as Dictionary).keys():
			if not String(k).is_valid_int():
				return {"ok": false, "error": "non-integer slot_actor_names key"}
			parsed_names[String(k).to_int()] = String((names_raw as Dictionary)[k])

	var parsed_quests: Dictionary = {}
	var parsed_index: Dictionary = {}
	for qid in (q_raw as Dictionary).keys():
		var qv: Variant = (q_raw as Dictionary)[qid]
		if not (qv is Dictionary):
			return {"ok": false, "error": "quest entry '%s' must be a Dictionary" % String(qid)}
		var q: Dictionary = (qv as Dictionary).duplicate(true)
		var sid_p := _parse_int64(q.get("situation_id", 0))
		var lid_p := _parse_int64(q.get("settlement_id", 0))
		var gid_p := _parse_int64(q.get("giver_id", 0))
		var gidx_p := _parse_int64(q.get("good_index", 0))
		var ev_p := _parse_int64(q.get("event", 0))
		var cev_p := _parse_int64(q.get("close_event", 0))
		var rbs_p := _parse_int64(q.get("resolved_by_slot", -1))
		var mt_p := _parse_int64(q.get("materialized_tick", 0))
		var ct_p := _parse_int64(q.get("closed_tick", -1))
		if not (bool(sid_p["ok"]) and bool(lid_p["ok"]) and bool(gid_p["ok"]) and bool(gidx_p["ok"]) and bool(ev_p["ok"]) and bool(cev_p["ok"]) and bool(rbs_p["ok"]) and bool(mt_p["ok"]) and bool(ct_p["ok"])):
			return {"ok": false, "error": "invalid integer in quest '%s'" % String(qid)}

		q["situation_id"] = int(sid_p["value"])
		q["settlement_id"] = int(lid_p["value"])
		q["giver_id"] = int(gid_p["value"])
		q["good_index"] = int(gidx_p["value"])
		q["event"] = int(ev_p["value"])
		q["close_event"] = int(cev_p["value"])
		q["player_linked"] = bool(q.get("player_linked", false))
		q["is_dark"] = bool(q.get("is_dark", false))
		q["resolved_by_slot"] = int(rbs_p["value"])
		q["materialized_tick"] = int(mt_p["value"])
		q["closed_tick"] = int(ct_p["value"])
		if q.has(BASE_REWARD_PAYOUT_KEY):
			var brc_p := _parse_int64(q[BASE_REWARD_PAYOUT_KEY])
			if not bool(brc_p["ok"]):
				return {"ok": false, "error": "invalid base reward payout in quest '%s'" % String(qid)}
			q[BASE_REWARD_PAYOUT_KEY] = int(brc_p["value"])
		if q.has(REWARD_PAYOUT_KEY):
			var rc_p := _parse_int64(q[REWARD_PAYOUT_KEY])
			if not bool(rc_p["ok"]):
				return {"ok": false, "error": "invalid reward payout in quest '%s'" % String(qid)}
			q[REWARD_PAYOUT_KEY] = int(rc_p["value"])

		var sub_ids: Array[int] = []
		if q.get("subject_ids") is Array:
			for sv in (q["subject_ids"] as Array):
				var sv_p := _parse_int64(sv)
				if not bool(sv_p["ok"]):
					return {"ok": false, "error": "invalid subject_id in quest '%s'" % String(qid)}
				sub_ids.append(int(sv_p["value"]))
		q["subject_ids"] = sub_ids
		q["subject_names"] = _copy_str_array(q.get("subject_names", []))
		q["why"] = _copy_str_array(q.get("why", []))

		var we_in: Array = []
		if q.get("why_events") is Array:
			for wev in (q["why_events"] as Array):
				if not (wev is Dictionary):
					return {"ok": false, "error": "invalid why_event entry in quest '%s'" % String(qid)}
				var wd: Dictionary = (wev as Dictionary).duplicate(true)
				var wid_p := _parse_int64(wd.get("id", 0))
				var wtk_p := _parse_int64(wd.get("tick", 0))
				var wk_p := _parse_int64(wd.get("kind", 0))
				var wdk_p := _parse_int64(wd.get("deed_kind", 0))
				var wsk_p := _parse_int64(wd.get("subkind", 0))
				var wpl_p := _parse_int64(wd.get("place", 0))
				if not (bool(wid_p["ok"]) and bool(wtk_p["ok"]) and bool(wk_p["ok"]) and bool(wdk_p["ok"]) and bool(wsk_p["ok"]) and bool(wpl_p["ok"])):
					return {"ok": false, "error": "invalid integer in why_event"}
				wd["id"] = int(wid_p["value"])
				wd["tick"] = int(wtk_p["value"])
				wd["kind"] = int(wk_p["value"])
				wd["kind_token"] = StringName(String(wd.get("kind_token", "")))
				wd["deed_kind"] = int(wdk_p["value"])
				wd["subkind"] = int(wsk_p["value"])
				wd["place"] = int(wpl_p["value"])
				wd["player_involved"] = bool(wd.get("player_involved", false))
				var causes := PackedInt64Array()
				if wd.get("causes") is Array or wd.get("causes") is PackedInt64Array:
					for cv in wd["causes"]:
						var cv_p := _parse_int64(cv)
						if not bool(cv_p["ok"]):
							return {"ok": false, "error": "invalid cause id in why_event"}
						causes.append(int(cv_p["value"]))
				wd["causes"] = causes
				we_in.append(wd)
		q["why_events"] = we_in

		if q.get("clock") is Dictionary:
			var cl: Dictionary = q["clock"]
			for ik: String in ["ticks_remaining", "days_remaining", "total_ticks", "elapsed_ticks", "strikes", "due_tick"]:
				if cl.has(ik):
					var ip := _parse_int64(cl[ik])
					if not bool(ip["ok"]):
						return {"ok": false, "error": "invalid clock.%s" % ik}
					cl[ik] = int(ip["value"])
			cl["ticks_remaining"] = maxi(0, int(cl.get("ticks_remaining", 0)))
			cl["days_remaining"] = maxi(0, int(cl.get("days_remaining", 0)))
			cl["progress"] = float(cl.get("progress", 0.0))
			cl["urgency"] = float(cl.get("urgency", 0.0))

		if q.get("complications") is Array:
			var comps_clean: Array[Dictionary] = []
			for cv in (q["complications"] as Array):
				if not (cv is Dictionary):
					return {"ok": false, "error": "invalid complication entry"}
				var cd: Dictionary = (cv as Dictionary).duplicate(true)
				var bi_p := _parse_int64(cd.get("beat_idx", 0))
				var st_p := _parse_int64(cd.get("surfaced_tick", -1))
				if not (bool(bi_p["ok"]) and bool(st_p["ok"])):
					return {"ok": false, "error": "invalid complication tick/index"}
				cd["beat_idx"] = int(bi_p["value"])
				cd["surfaced_tick"] = int(st_p["value"])
				cd["active"] = bool(cd.get("active", false))
				comps_clean.append(cd)
			q["complications"] = comps_clean

		if q.get("active_complication") is Dictionary and not (q["active_complication"] as Dictionary).is_empty():
			var ac: Dictionary = q["active_complication"]
			var ac_bi := _parse_int64(ac.get("beat_idx", 0))
			var ac_st := _parse_int64(ac.get("surfaced_tick", -1))
			if not (bool(ac_bi["ok"]) and bool(ac_st["ok"])):
				return {"ok": false, "error": "invalid active_complication tick/index"}
			ac["beat_idx"] = int(ac_bi["value"])
			ac["surfaced_tick"] = int(ac_st["value"])
			ac["active"] = bool(ac.get("active", false))

		if q.get("surfaces") is Dictionary:
			var surf: Dictionary = q["surfaces"]
			if surf.get("approaches") is Array:
				var app_clean: Array[Dictionary] = []
				for av in (surf["approaches"] as Array):
					if av is Dictionary:
						app_clean.append((av as Dictionary).duplicate(true))
				surf["approaches"] = app_clean
			if surf.get("beat_lines") is Array:
				var bl_clean: Array[Dictionary] = []
				for bv in (surf["beat_lines"] as Array):
					if not (bv is Dictionary):
						return {"ok": false, "error": "invalid beat_line entry"}
					var bd: Dictionary = (bv as Dictionary).duplicate(true)
					var bi_p := _parse_int64(bd.get("beat_idx", 0))
					if not bool(bi_p["ok"]):
						return {"ok": false, "error": "invalid beat_line beat_idx"}
					bd["beat_idx"] = int(bi_p["value"])
					bd["diegetic"] = bool(bd.get("diegetic", true))
					bl_clean.append(bd)
				surf["beat_lines"] = bl_clean

		parsed_quests[String(qid)] = q
		parsed_index[int(q["situation_id"])] = String(qid)

	world_seed = int(seed_p["value"])
	moot_sync_enabled = bool(d.get("moot_sync_enabled", true))
	shared_party_credit = bool(d.get("shared_party_credit", false))
	var rs_v: Variant = d.get("knob_reward_scale", 1.0)
	if (rs_v is int or rs_v is float) and not (rs_v is bool) and is_finite(float(rs_v)):
		knob_reward_scale = clampf(float(rs_v), 0.25, 3.0)
	else:
		knob_reward_scale = 1.0
	knob_journal_hints = normalize_journal_hint_mode(d.get("knob_journal_hints", "light"), "light")
	var cbr_v: Variant = d.get("knob_callback_rate", 1.0)
	if (cbr_v is int or cbr_v is float) and not (cbr_v is bool) and is_finite(float(cbr_v)):
		knob_callback_rate = clampf(float(cbr_v), 0.0, 2.0)
	else:
		knob_callback_rate = 1.0
	var lrr_v: Variant = d.get("knob_lure_rate", 1.0)
	if (lrr_v is int or lrr_v is float) and not (lrr_v is bool) and is_finite(float(lrr_v)):
		knob_lure_rate = clampf(float(lrr_v), 0.0, 2.0)
	else:
		knob_lure_rate = 1.0
	_last_sync_tick = int(sync_tick_p["value"])
	if restore_slots:
		_slot_pending_seq = parsed_seq
		_slot_actor_names = parsed_names
	_quests = parsed_quests
	_situation_index = parsed_index
	return {"ok": true, "error": ""}


# ------------------------------------------------------------------ Internals
## What every quest's wording reads of the realm (names, people, caravans) at this minute.
func world_context(chronicle: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = world_context_q43(chronicle)
	ValleyLife.QE("quest_director.world_context", _qt)
	return _qr


func world_context_q43(chronicle: Object) -> Dictionary:
	return _build_world_context(chronicle, chronicle.view())


## The places the realm's situations stand at, each once: syncing them one by one is syncing them all. [] when some stand at no
## place (the caller syncs the whole then).
func situation_places(chronicle: Object) -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = situation_places_q43(chronicle)
	ValleyLife.QE("quest_director.situation_places", _qt)
	return _qr


func situation_places_q43(chronicle: Object) -> Array[int]:
	var seen := {}
	var out: Array[int] = []
	var view: Object = chronicle.view()
	for list: Array in [view.get_active_situations(0), view.get_all_situations(0)]:
		for s: Variant in list:
			if not (s is Dictionary):
				continue
			var p := int((s as Dictionary).get("place", 0))
			if p == 0:
				var none: Array[int] = []
				return none
			if not seen.has(p):
				seen[p] = true
				out.append(p)
	return out


func _build_world_context(chronicle: Object, view: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _build_world_context_q43(chronicle, view)
	ValleyLife.QE("quest_director._build_world_context", _qt)
	return _qr


func _build_world_context_q43(chronicle: Object, view: Object) -> Dictionary:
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _resolve_deed_actor_slot_q43(chronicle, ctx, why_events)
	ValleyLife.QE("quest_director._resolve_deed_actor_slot", _qt)
	return _qr


func _resolve_deed_actor_slot_q43(chronicle: Object, ctx: Dictionary, why_events: Array) -> Dictionary:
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
	var _qt := ValleyLife.QB()
	_preserve_stable_ticks_q43(q, existing_q)
	ValleyLife.QE("quest_director._preserve_stable_ticks", _qt)


static func _preserve_stable_ticks_q43(q: Dictionary, existing_q: Dictionary) -> void:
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
	var _qt := ValleyLife.QB()
	var _qr: String = _match_possessive_pronoun_q43(text, person_name)
	ValleyLife.QE("quest_director._match_possessive_pronoun", _qt)
	return _qr


static func _match_possessive_pronoun_q43(text: String, person_name: String) -> String:
	var parts := person_name.strip_edges().split(" ")
	var first := String(parts[0]) if not parts.is_empty() else ""
	var pron := "theirs"
	if first in _QuestNames.male_given_names():
		pron = "his"
	elif first in _QuestNames.female_given_names():
		pron = "hers"
	var out := text
	out = out.replace("what is his.", "what is %s." % pron)
	out = out.replace("what is hers.", "what is %s." % pron)
	return out


static func _pick_from(arr: Variant, w_seed: int, sid: int, stream: int, key: int, n: int = 0) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_from_q43(arr, w_seed, sid, stream, key, n)
	ValleyLife.QE("quest_director._pick_from", _qt)
	return _qr


static func _pick_from_q43(arr: Variant, w_seed: int, sid: int, stream: int, key: int, n: int = 0) -> String:
	if arr is Array and not (arr as Array).is_empty():
		var picked: Variant = _Rng.pick_from(arr as Array, w_seed, sid, stream, key, n)
		return String(picked) if picked != null else ""
	return ""


static func _pick_other_settlement(setl_names: Dictionary, exclude_id: int, w_seed: int, sid: int, key: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_other_settlement_q43(setl_names, exclude_id, w_seed, sid, key)
	ValleyLife.QE("quest_director._pick_other_settlement", _qt)
	return _qr


static func _pick_other_settlement_q43(setl_names: Dictionary, exclude_id: int, w_seed: int, sid: int, key: int) -> String:
	var ids: Array[int] = []
	for k in setl_names.keys():
		if int(k) != exclude_id:
			ids.append(int(k))
	ids.sort()
	if ids.is_empty():
		return "a neighbouring town"
	var idx := _Rng.draw_int_range(w_seed, sid, _Rng.STREAM_QST_BEAT, key, 0, 0, ids.size() - 1)
	return String(setl_names[ids[idx]])


static func _pick_local_notable_name(notables_by_setl: Dictionary, place_id: int, exclude_id: int, w_seed: int, sid: int, key: int, fallback: String, exclude_name := "") -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_local_notable_name_q43(notables_by_setl, place_id, exclude_id, w_seed, sid, key, fallback, exclude_name)
	ValleyLife.QE("quest_director._pick_local_notable_name", _qt)
	return _qr


static func _pick_local_notable_name_q43(notables_by_setl: Dictionary, place_id: int, exclude_id: int, w_seed: int, sid: int, key: int, fallback: String, exclude_name := "") -> String:
	var list: Array = notables_by_setl.get(place_id, [])
	var cands: Array[String] = []
	for n in list:
		if n is Dictionary and int(n.get("id", 0)) != exclude_id:
			var nm := String(n.get("name", ""))
			if not nm.is_empty() and nm != exclude_name:
				cands.append(nm)
	if cands.is_empty():
		return fallback
	var idx := _Rng.draw_int_range(w_seed, sid, _Rng.STREAM_QST_BEAT, key, 0, 0, cands.size() - 1)
	return cands[idx]


static func _pick_giver_voice(qk: Dictionary, giver_role: String, w_seed: int, sid: int, key: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pick_giver_voice_q43(qk, giver_role, w_seed, sid, key)
	ValleyLife.QE("quest_director._pick_giver_voice", _qt)
	return _qr


static func _pick_giver_voice_q43(qk: Dictionary, giver_role: String, w_seed: int, sid: int, key: int) -> String:
	var givers: Array = qk.get("givers", [])
	for g in givers:
		if g is Dictionary:
			var flt: Dictionary = g.get("filter", {})
			var r: Variant = flt.get("role", "")
			if (r is String and r == giver_role) or (r is Array and giver_role in r):
				return String(g.get("voice", "duty"))
	if not givers.is_empty() and givers[0] is Dictionary:
		var idx := _Rng.draw_int_range(w_seed, sid, _Rng.STREAM_QST_BEAT, key, 0, 0, givers.size() - 1)
		return String((givers[idx] as Dictionary).get("voice", "duty"))
	return "duty"


static func _stance_for_stage(stage: String, quest_state: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _stance_for_stage_q43(stage, quest_state)
	ValleyLife.QE("quest_director._stance_for_stage", _qt)
	return _qr


static func _stance_for_stage_q43(stage: String, quest_state: String) -> String:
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
	var _qt := ValleyLife.QB()
	var _qr: String = _extract_cause_summary_q43(why_chain, state_tok, sit_kind, place_name)
	ValleyLife.QE("quest_director._extract_cause_summary", _qt)
	return _qr


static func _extract_cause_summary_q43(why_chain: Array, state_tok: String, sit_kind: String = "", place_name: String = "") -> String:
	for i in range(1, why_chain.size()):
		var raw := String(why_chain[i]).strip_edges()
		if raw.is_empty():
			continue
		if raw.find("SITUATION ") != -1 and raw.find(" opens ") != -1:
			continue
		return _ChronicleFormat.format_why_line(raw)
	if state_tok == "moot":
		var where := " in %s" % place_name if not place_name.is_empty() else ""
		var organic: Dictionary = _prose("organic_resolution")
		return String(organic.get(sit_kind, organic.get("_", "%s"))) % where
	if not why_chain.is_empty():
		var first := String(why_chain[0]).strip_edges()
		if not first.is_empty() and not (first.find("SITUATION ") != -1 and first.find(" opens ") != -1):
			return _ChronicleFormat.format_why_line(first)
	return "Closed organically (%s)" % state_tok


static func _parse_int64(v: Variant) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _parse_int64_q43(v)
	ValleyLife.QE("quest_director._parse_int64", _qt)
	return _qr


static func _parse_int64_q43(v: Variant) -> Dictionary:
	if v is int and not (v is bool):
		return {"ok": true, "value": int(v)}
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(_Rng.I64_TAG):
			return _Rng.from_hex64(d[_Rng.I64_TAG], false)
		return {"ok": false, "value": 0}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= float(_Rng.MAX_JSON_SAFE_INT) and fv == floor(fv):
			return {"ok": true, "value": int(fv)}
		return {"ok": false, "value": 0}
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return {"ok": true, "value": s.to_int()}
		return {"ok": false, "value": 0}
	return {"ok": false, "value": 0}


static func _to_int_array(v: Variant) -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = _to_int_array_q43(v)
	ValleyLife.QE("quest_director._to_int_array", _qt)
	return _qr


static func _to_int_array_q43(v: Variant) -> Array[int]:
	var out: Array[int] = []
	if v is PackedInt64Array or v is Array:
		for x in v:
			var xi := int(x)
			if xi != 0:
				out.append(xi)
	return out


static func _copy_str_array(arr: Variant) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _copy_str_array_q43(arr)
	ValleyLife.QE("quest_director._copy_str_array", _qt)
	return _qr


static func _copy_str_array_q43(arr: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr is Array:
		for x in arr:
			out.append(String(x))
	return out
