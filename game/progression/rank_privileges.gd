class_name RankPrivileges
extends RefCounted
## P5 "rank gates verbs" (GAME_PLAN 4.9): the data table of what each FactionLedger rank unlocks in the live valley
## (data/progression/rank_privileges.json), the war band a rank may lead (`max_band_size`), the lines the standing
## page prints, and the live knob reader the P5 valley lanes share (`knob`: New Journey overrides over the schema's
## default, read at the moment of use so a changed override takes effect at once).
## Pure data and arithmetic: no player state here (ValleyRankVerbs keeps the per-slot state). No RNG.

const DATA_PATH := "progression/rank_privileges.json"

static var _data: Dictionary = {}
static var _schema_defaults: Dictionary = {}
static var _defaults_lock := Mutex.new()      # workers may ask first


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"verbs": [], "war_band": {"by_rank": [0]}, "words": {}}
	return _data


static func verbs() -> Array:
	return data().get("verbs", []) as Array


static func verb(verb_id: String) -> Dictionary:
	for v: Variant in verbs():
		if v is Dictionary and String((v as Dictionary).get("id", "")) == verb_id:
			return v as Dictionary
	return {}


## The verbs used at one host ("encounter:road_patrol", "station:sparring_ring", "waystone:<id>").
static func verbs_at(host: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Variant in verbs():
		if v is Dictionary and String((v as Dictionary).get("host", "")) == host:
			out.append(v as Dictionary)
	return out


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func realm_change(key: String) -> Variant:
	return (data().get("realm_changes", {}) as Dictionary).get(key, null)


static func rank_label(rank_index: int) -> String:
	var lad := FactionLedger.RANK_LADDER
	return String((lad[clampi(rank_index, 0, lad.size() - 1)] as Dictionary)["label"])


static func rank_min_standing(rank_index: int) -> int:
	var lad := FactionLedger.RANK_LADDER
	return int((lad[clampi(rank_index, 0, lad.size() - 1)] as Dictionary)["min_standing"])


## Whether a rep row ({rank_index, standing}) opens `verb_def`: {ok, reason, need_rank, need_standing}.
static func check(rep: Dictionary, verb_def: Dictionary) -> Dictionary:
	var need := int(verb_def.get("min_rank", 0))
	var have := int(rep.get("rank_index", 0))
	if have < need:
		return {"ok": false, "reason": "rank", "need_rank": need, "have_rank": have}
	var need_st := rank_min_standing(need) if need > 0 else -1000
	if int(rep.get("standing", 0)) < need_st:
		return {"ok": false, "reason": "standing", "need_rank": need, "need_standing": need_st, "have_standing": int(rep.get("standing", 0))}
	return {"ok": true, "reason": "", "need_rank": need}


## How many fighters a slot of `rank_index` may lead (data war_band.by_rank x player.war_band_scale).
static func band_size_for_rank(rank_index: int, scale: float = 1.0) -> int:
	var by: Array = (data().get("war_band", {}) as Dictionary).get("by_rank", [0]) as Array
	if by.is_empty():
		return 0
	var base := int(by[clampi(rank_index, 0, by.size() - 1)])
	return maxi(0, int(round(float(base) * maxf(0.0, scale))))


## What a verb gives, in words: the band he may lead and the days as this journey has them.
static func effect_of(verb_def: Dictionary, band: int, session: Object = null) -> String:
	return String(verb_def.get("effect", "")).format({"band": band,
		"requisition_days": VoiceWords.number(int(knob(session, "player.requisition_days", 7))),
		"levy_days": VoiceWords.number(int(knob(session, "player.levy_days", 7)))})


## The same verbs for a page of its own: [{label, effect, open, rank}], the highest rank's first.
static func rows(rep: Dictionary, session: Object = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var band := band_size_for_rank(int(rep.get("rank_index", 0)), float(knob(session, "player.war_band_scale", 1.0)))
	for v: Variant in verbs():
		var vd: Dictionary = v
		if bool(vd.get("page", true)):
			var need := int(vd.get("min_rank", 0))
			var open := bool(check(rep, vd)["ok"])
			out.append({"label": String(vd.get("label", "")), "open": open, "rank": need,
				"effect": effect_of(vd, band if open else band_size_for_rank(need, float(knob(session, "player.war_band_scale", 1.0))), session)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) > int(b["rank"]))
	return out


## The standing page's P5 lines for one rep row: the rank, the next rank's requirement, each verb open or shut
## (numbers visible). `realm_name` and `band` fill the words.
static func page_lines(rep: Dictionary, realm_name: String, band: int, with_verbs: bool = true) -> Array[String]:
	var out: Array[String] = []
	var ridx := int(rep.get("rank_index", 0))
	out.append(word("rank_line", {"realm": realm_name, "rank": rank_label(ridx), "standing": int(rep.get("standing", 0)),
		"trust": int(rep.get("trust", 0))}))
	if ridx + 1 < FactionLedger.RANK_LADDER.size():
		var nx: Dictionary = FactionLedger.RANK_LADDER[ridx + 1]
		out.append(word("next_line", {"rank": String(nx["label"]), "standing": int(nx["min_standing"]),
			"trust": int(nx["min_trust"]), "deeds": int(nx["min_deeds"])}))
	for v: Variant in (verbs() if with_verbs else []):
		var vd: Dictionary = v
		if not bool(vd.get("page", true)):
			continue
		var c := check(rep, vd)
		var eff := effect_of(vd, band)
		var key := "verb_open" if bool(c["ok"]) else "verb_shut"
		out.append(word(key, {"label": String(vd.get("label", vd.get("id", ""))), "rank": rank_label(int(vd.get("min_rank", 0))), "effect": eff}))
	return out


## The standing page's P5 lines for `faction_id` (CharacterScreen): the ledger's provider when the live valley set
## one (ValleyRankVerbs: live knobs), else the data table at the default band scale.
static func lines_for(ledger: FactionLedger, slot: int, faction_id: String) -> Array[String]:
	if ledger == null or not ledger.has_slot(slot) or not ledger.factions.has(faction_id):
		return [] as Array[String]
	if ledger.page_lines_provider.is_valid():
		var got: Variant = ledger.page_lines_provider.call(slot, faction_id)
		if got is Array:
			var out: Array[String] = []
			for l: Variant in got:
				out.append(String(l))
			return out
	var rep := ledger.get_faction_rep(slot, faction_id)
	return page_lines(rep, String((ledger.factions[faction_id] as Dictionary).get("name", faction_id)),
		band_size_for_rank(int(rep.get("rank_index", 0)), 1.0))


# ------------------------------------------------------------------ live knobs

static func _schema_default(key: String) -> Variant:
	_defaults_lock.lock()
	var got: Variant = _schema_default_locked(key)
	_defaults_lock.unlock()
	return got


static func _schema_default_locked(key: String) -> Variant:
	if _schema_defaults.is_empty():
		var sch: Variant = DataRoot.load_json("config/schema.json")
		if sch is Dictionary and (sch as Dictionary).get("knobs") is Array:
			for kb: Variant in (sch as Dictionary)["knobs"]:
				if kb is Dictionary:
					_schema_defaults[String((kb as Dictionary).get("key", ""))] = (kb as Dictionary).get("default")
	return _schema_defaults.get(key, null)


## A knob's live value for `session` (anything with a `game_session` whose `config_overrides` holds the New Journey
## overrides): the override when set, else the schema default, else `fallback`.
static func knob(session: Object, key: String, fallback: Variant) -> Variant:
	if is_instance_valid(session):
		var gs: Variant = session.get(&"game_session")
		if gs is Object and (gs as Object).get(&"config_overrides") is Dictionary:
			var ov: Dictionary = (gs as Object).get(&"config_overrides")
			if ov.has(key):
				return ov[key]
	var d: Variant = _schema_default(key)
	return fallback if typeof(d) == TYPE_NIL else d
