class_name WarCampaignLog
extends RefCounted
## Cloud U: what each player slot has been told of the realm's war, and its march (ValleyWarCampaign). Saved as the
## GameSession subsystem `war_campaign` (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##   told   key -> Chronicle tick ("decl|<war>", "march|<army>", "warn|<a>|<b>", "battles|<war>|<won>|<lost>",
##          "terms_refused|<war>", "peace|<war>"); capped at ValleyWarCampaign.TOLD_CAP (the oldest goes first)
##   cost0  war key -> the realm's treasury when the war was first seen (the peace says what the war cost)
##   march  {army, h, t0, realm}: a march with the host in progress ({} = none); realm 0 is the town's own
##   reign  the realm the slot ruled when last looked at (0: none): a reign's end is told once
##   word   {text, since}: news a messenger carries and has not told yet (WarMessenger; absent in older saves)
##   cards  [{kind, key, text, since}]: the cards asked and not yet answered, oldest first; a load asks them again (absent in
##          older saves: none). `since`: when the one who brings it set out (WarMessenger; 0 or absent: not yet)
## The object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "war_campaign"
const META := &"war_campaign_log"
const SCHEMA_VERSION := 1

const CARDS_CAP := 6
const TEXT_CAP := 800

var _slots: Dictionary = {}
var loads := 0                     # counts from_dict: the campaign drops what it held from before a load


static func register(session: Object) -> WarCampaignLog:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd register:29")
	var cur: WarCampaignLog = session.get_meta(META) as WarCampaignLog if session.has_meta(META) else null
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd register:30")
	if cur == null:
		cur = WarCampaignLog.new()
		session.set_meta(META, cur)
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd register:33")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd register:34")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd register:36")
	return cur


static func of(session: Object) -> WarCampaignLog:
	var zzt := Time.get_ticks_usec()
	return register(session)


func slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(s):
		_slots[s] = {"told": {}, "cost0": {}, "march": {}, "cards": [], "word": {}, "reign": 0}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd slot:46")
	return _slots[s]


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(s: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s < 0 or not _slots.has(s):
		return {}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd to_dict:70")
	var st: Dictionary = _slots[s]
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd to_dict:71")
	return {"schema_version": SCHEMA_VERSION, "told": (st["told"] as Dictionary).duplicate(), "cost0": (st["cost0"] as Dictionary).duplicate(),
		"march": (st["march"] as Dictionary).duplicate(), "cards": (st["cards"] as Array).duplicate(true), "word": (st.get("word", {}) as Dictionary).duplicate(), "reign": int(st.get("reign", 0))}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s is int):
		return {"ok": false, "error": "PLYR.war_campaign needs a slot"}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:78")
	var si := int(s)
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:79")
	loads += 1
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:80")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].war_campaign is not a Dictionary" % si}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:82")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:83")
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:86")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("told") is Dictionary) or not (dd.get("cost0") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].war_campaign: bad schema" % si}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:88")
	var told := {}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:89")
	for k: Variant in (dd["told"] as Dictionary).keys():
		told[String(k)] = int((dd["told"] as Dictionary)[k])         # a save's JSON numbers come back as floats
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:91")
	var cost0 := {}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:92")
	for k2: Variant in (dd["cost0"] as Dictionary).keys():
		cost0[String(k2)] = int((dd["cost0"] as Dictionary)[k2])
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:94")
	var march := {}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:95")
	var m_v: Variant = dd.get("march", {})
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:96")
	if m_v is Dictionary and not (m_v as Dictionary).is_empty():
		march = {"army": int((m_v as Dictionary).get("army", 0)), "h": int((m_v as Dictionary).get("h", 0)), "t0": int((m_v as Dictionary).get("t0", 0)),
			"realm": int((m_v as Dictionary).get("realm", 0))}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:99")
	var cards: Array = []
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:100")
	var c_v: Variant = dd.get("cards", [])
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:101")
	if c_v is Array:
		for q: Variant in c_v as Array:
			if q is Dictionary and cards.size() < CARDS_CAP:
				cards.append({"kind": String((q as Dictionary).get("kind", "")), "key": String((q as Dictionary).get("key", "")),
					"text": String((q as Dictionary).get("text", "")).left(TEXT_CAP), "since": int((q as Dictionary).get("since", 0))})
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:106")
	var word := {}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:107")
	var w_v: Variant = dd.get("word", {})
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:108")
	if w_v is Dictionary and String((w_v as Dictionary).get("text", "")) != "":
		word = {"text": String(w_v["text"]).left(TEXT_CAP), "since": int((w_v as Dictionary).get("since", 0))}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:110")
	_slots[si] = {"told": told, "cost0": cost0, "march": march, "cards": cards, "word": word, "reign": int(dd.get("reign", 0))}
	zzt = LoadTrace.zz(zzt, "war_campaign_log.gd from_dict:111")
	return {"ok": true, "error": ""}
