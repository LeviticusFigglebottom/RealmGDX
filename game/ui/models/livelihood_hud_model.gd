class_name LivelihoodHudModel
extends SessionCardsModel
## M11 HUD and card models, headless (Track 3b): the needs bars under player.needs = full, the illness cards and
## a livelihood summary (fields, catch, homesteads, businesses) for one player slot. Reads the valley's
## LivelihoodsSession; acts only through ValleySession.submit_sim_command (eat, needs_consume, needs_rest,
## cure_disease, farm_*, fish_cast and the rest of LivelihoodsSession.M11_OP_SPECS).
##
## Every bar has a band (fine / low / bad / dire) whose status carries a tone, a mark of its own shape and a word,
## and a fill that always runs "more is better" so a bar reads the same way for every need (G-34).
## Under player.needs = off the HUD shows no bars; under wet_cold only warmth and dryness.

## need id -> [state key, inverted]: inverted needs count up toward trouble (hunger 0 = full).
const NEEDS := {
	"hunger": ["hunger", true],
	"thirst": ["thirst", true],
	"rest": ["fatigue", true],
	"warmth": ["warmth", false],
	"clean": ["cleanliness", false],
	"dry": ["wetness", true],
}
const NEED_ORDER: Array[String] = ["hunger", "thirst", "rest", "warmth", "clean", "dry"]
const WET_COLD_NEEDS: Array[String] = ["warmth", "dry"]
## fill (0..100, more is better) at or above which a band holds.
const BANDS: Array = [[60.0, "fine", "ready"], [35.0, "low", "caution"], [15.0, "bad", "warning"], [0.0, "dire", "critical"]]
const DISEASE_STAGE_STATUS := {"incubating": "info", "symptomatic": "warning", "acute": "critical", "recovering": "caution"}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _liv() -> LivelihoodsSession:
	if session == null:
		return null
	var l: Variant = session.get(&"livelihoods")
	return l as LivelihoodsSession if l is LivelihoodsSession else null


func needs_mode() -> String:
	var l := _liv()
	return String(l.needs_disease.mode) if l != null else String(FullNeedsDiseaseSim.MODE_OFF)


static func band_of(fill: float) -> Array:
	for b_v: Variant in BANDS:
		var b: Array = b_v
		if fill >= float(b[0]):
			return b
	return BANDS[BANDS.size() - 1]


## {mode, bars: [{id, label, fill, band, status}], worst, text}. No bars when needs are off.
func needs_hud() -> Dictionary:
	var l := _liv()
	var mode := needs_mode()
	var bars: Array = []
	var worst := ""
	var worst_fill := 101.0
	if l != null and mode != String(FullNeedsDiseaseSim.MODE_OFF):
		var st := l.needs_disease.state_of(player_slot)
		for nid: String in NEED_ORDER:
			if mode == String(FullNeedsDiseaseSim.MODE_WET_COLD) and not (nid in WET_COLD_NEEDS):
				continue
			var spec: Array = NEEDS[nid]
			var raw := clampf(float(st.get(String(spec[0]), 0.0)), 0.0, 100.0)
			var fill := 100.0 - raw if bool(spec[1]) else raw
			var band := band_of(fill)
			bars.append({
				"id": nid,
				"label": t("hud.needs.%s" % nid),
				"fill": snappedf(fill, 0.1),
				"band": String(band[1]),
				"status": status(String(band[2]), "hud.needs.band.%s" % String(band[1])),
			})
			if fill < worst_fill:
				worst_fill = fill
				worst = nid
	var text := ""
	if not bars.is_empty():
		var wb := band_of(worst_fill)
		text = t("hud.needs.all_fine") if String(wb[1]) == "fine" else t("hud.needs.worst", {
			"need": t("hud.needs.%s" % worst), "band": t("hud.needs.band.%s" % String(wb[1]))})
	return {"mode": mode, "bars": bars, "worst": worst, "text": text}


## One card per illness this slot carries, sorted by id: stage, remedies, what it costs the body.
func illness_cards() -> Array:
	var out: Array = []
	var l := _liv()
	if l == null:
		return out
	var st := l.needs_disease.state_of(player_slot)
	var ds: Dictionary = st.get("diseases", {})
	var ids := ds.keys()
	ids.sort()
	for did_v: Variant in ids:
		var did := String(did_v)
		var rec: Dictionary = ds[did_v]
		var def: Dictionary = FullNeedsDiseaseSim.DISEASES.get(did, {})
		var stage := String(rec.get("stage", "incubating"))
		var lines: Array = [t("card.illness.stage.%s" % stage)]
		var remedies: Array = def.get("remedies", [])
		if not remedies.is_empty():
			lines.append(tp("card.illness.remedies", remedies.size()))
		if bool(def.get("contagious", false)):
			lines.append(t("card.illness.contagious"))
		var c := card("illness.%s" % did, String(def.get("name", did.capitalize())), lines,
			status(String(DISEASE_STAGE_STATUS.get(stage, "info")), "card.illness.stage.%s" % stage), true)
		c["disease_id"] = did
		c["remedies"] = remedies.duplicate()
		c["actions"] = ["cure_disease"]
		out.append(c)
	return out


## {fields, pantry, catch, homesteads, businesses, card}: a count of what this slot works and owns.
func livelihood_card() -> Dictionary:
	var l := _liv()
	if l == null:
		return card("livelihood", t("card.livelihood.title"), [], status("idle"), false, t("error.action.not_ready"))
	var ff := l.farming_fishing.state_of(player_slot)
	var hb := l.homesteads.state_of(player_slot)
	var fields := (ff.get("plots", {}) as Dictionary).size()
	var pantry := 0
	for v: Variant in (ff.get("harvest_pantry", {}) as Dictionary).values():
		pantry += int(v)
	var led_creel := ValleyLand.ledger_creel(session, player_slot)   # cloud W: in the valley the catch is in the ledger
	var fish := (ff.get("fish_creel", []) as Array).size() + int(led_creel["fresh"]) + int(led_creel["salted"])
	var homes := (hb.get("homesteads", {}) as Dictionary).size()
	var shops := (hb.get("businesses", {}) as Dictionary).size()
	var lines: Array = [
		tp("card.livelihood.fields", fields),
		tp("card.livelihood.pantry", pantry),
		tp("card.livelihood.catch", fish),
		tp("card.livelihood.homesteads", homes),
		tp("card.livelihood.businesses", shops),
	]
	var idle := fields + pantry + fish + homes + shops == 0
	var c := card("livelihood", t("card.livelihood.title"), lines,
		status("idle", "card.livelihood.none_yet") if idle else status("active", "card.livelihood.working"), true)
	c["counts"] = {"fields": fields, "pantry": pantry, "catch": fish, "homesteads": homes, "businesses": shops}
	return c


func snapshot() -> Dictionary:
	return {
		"slot": player_slot,
		"needs": needs_hud(),
		"illness": illness_cards(),
		"livelihood": livelihood_card(),
	}
