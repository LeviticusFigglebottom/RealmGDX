class_name RealmKnobs
extends RefCounted
## Lane M tunables of the realm watch and the clock's realm-aware news (data/config/schema.json, group `politics`,
## tier hidden). Read live: every call looks at the session's validated config overrides first, then the schema
## default, then the fallback given here. Presentation only: no Chronicle draw reads them (scope `player` keeps them
## out of the Chronicle's KNOB table and hash; the host's value is the one a shared valley uses).

const NEWS_FLOOR_REALM := "politics.news_floor_realm"
const WATCH_REACH_KM := "politics.watch_reach_km"
const LEVY_NAMED_MAX := "politics.levy_named_max"
const LEVY_FELL_RATE := "politics.levy_fell_rate"
const LEVY_WOUNDED_RATE := "politics.levy_wounded_rate"
const RECENT_SUCCESSION_DAYS := "politics.recent_succession_days"
const BATTLE_TROOPS_PER_SOLDIER := "politics.battle_troops_per_soldier"
const BATTLE_SLICE_MIN := "politics.battle_slice_min"
const BATTLE_SLICE_MAX := "politics.battle_slice_max"
const BATTLE_MEET_KM := "politics.battle_meet_km"
const BATTLE_LEAVE_M := "politics.battle_leave_m"
const TITHE_EVERY_DAYS := "politics.tithe_every_days"
const TITHE_WAR_BP := "politics.tithe_war_bp"
const TOLL_BASE_CP := "politics.toll_base_cp"
const TOLL_MAX_CP := "politics.toll_max_cp"
const REFUGEE_WALKERS_MAX := "politics.refugee_walkers_max"
const REFUGEE_FOOD_BP := "politics.refugee_food_bp"
# The Chronicle's own decree knobs, read only to tell their price on the decree's card (DirectiveDesk.price_text).
const DIRECTIVE_TAX_RAISE := "politics.directive_tax_raise"
const DIRECTIVE_TAX_LOWER := "politics.directive_tax_lower"
const DIRECTIVE_UNREST_RAISE := "politics.directive_unrest_raise"
const DIRECTIVE_MUSTER_LEVY := "politics.directive_muster_levy"
const DIRECTIVE_WALL_COST := "politics.directive_wall_cost"

const FALLBACK := {
	NEWS_FLOOR_REALM: 0.15,
	WATCH_REACH_KM: 1.2,
	LEVY_NAMED_MAX: 3,
	LEVY_FELL_RATE: 0.15,
	LEVY_WOUNDED_RATE: 0.25,
	RECENT_SUCCESSION_DAYS: 90,
	BATTLE_TROOPS_PER_SOLDIER: 28,
	BATTLE_SLICE_MIN: 12,
	BATTLE_SLICE_MAX: 30,
	BATTLE_MEET_KM: 2.5,
	BATTLE_LEAVE_M: 70.0,
	TITHE_EVERY_DAYS: 7,
	TITHE_WAR_BP: 150,
	TOLL_BASE_CP: 3,
	TOLL_MAX_CP: 30,
	REFUGEE_WALKERS_MAX: 3,
	REFUGEE_FOOD_BP: 400,
	DIRECTIVE_TAX_RAISE: 1.5,
	DIRECTIVE_TAX_LOWER: 0.5,
	DIRECTIVE_UNREST_RAISE: 0.1,
	DIRECTIVE_MUSTER_LEVY: 1.5,
	DIRECTIVE_WALL_COST: 1000,
}

static var _defaults: Dictionary = {}
static var _defaults_lock := Mutex.new()  # a dungeon level built on a worker asks too


static func _schema_defaults() -> Dictionary:
	_defaults_lock.lock()
	var d := _defaults_locked()
	_defaults_lock.unlock()
	return d


static func _defaults_locked() -> Dictionary:
	if not _defaults.is_empty():
		return _defaults
	var out := FALLBACK.duplicate()
	var sc: Variant = DataRoot.load_json("config/schema.json")
	if sc is Dictionary:
		for k_v: Variant in ((sc as Dictionary).get("knobs", []) as Array):
			if k_v is Dictionary and out.has(String((k_v as Dictionary).get("key", ""))):
				out[String(k_v["key"])] = (k_v as Dictionary).get("default", out[String(k_v["key"])])
	_defaults = out
	return _defaults


## The knob's live value for `session` (a ValleySession, or null for the default).
static func value(session: Object, key: String) -> Variant:
	if is_instance_valid(session):
		var gs: Variant = session.get(&"game_session")
		if gs is Object and is_instance_valid(gs):
			var ov: Variant = (gs as Object).get(&"config_overrides")
			if ov is Dictionary and (ov as Dictionary).has(key):
				return (ov as Dictionary)[key]
	return _schema_defaults().get(key, FALLBACK.get(key))


static func f(session: Object, key: String) -> float:
	var v: Variant = value(session, key)
	return float(v) if (v is float or v is int) and not (v is bool) else float(FALLBACK.get(key, 0.0))


static func i(session: Object, key: String) -> int:
	var v: Variant = value(session, key)
	return int(v) if (v is float or v is int) and not (v is bool) else int(FALLBACK.get(key, 0))
