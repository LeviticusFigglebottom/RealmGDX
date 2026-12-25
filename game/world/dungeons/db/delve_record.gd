class_name DelveRecord
extends RefCounted
## What a delve leaves in the save and in the world's memory (docs/cloud/db/DIFFICULTY.md "Remembered").
##
## Two actions of the site dungeon bus op (site_dungeon_progress, ValleySession.record_site_dungeon_progress):
##   delve_supply  arg level      the slot found the setting's supplies on that level (once a level, per player)
##   delve_fall    arg {outcome, text, journal, rumour}  the slot fell in the place and lived (DelveDefeat)
## Both write into SiteDungeonSave's optional sets (written only when they hold something, so an older save stays
## byte-equal): per slot `delve_marks` ("supply:L00", "fall:01:dragged_out"), shared `delve_falls`
## ("s000:01:dragged_out": the place remembers every fall, whoever it was). `after` turns a fall into the journal
## entry, a deed on the notice feed and a rumour the nearest settlement's people tell (SettlementReasons.news_for
## reads the slot's quest-log rumours there).

const MAX_FALLS := 99            # the count in a mark is two digits; past it the place stops counting, not the game


static func apply(save: SiteDungeonSave, slot: int, site_id: String, action: String, arg: Variant) -> Dictionary:
	if save == null or not SiteDungeonSave.is_valid_slot(slot) or site_id == "":
		return {"ok": false, "first": false, "events": []}
	var st := save._slot_site(slot, site_id)
	if not st.has("delve_marks"):
		st["delve_marks"] = []
	match action:
		"delve_supply":
			var lv := int(arg)
			if lv < 0:
				return {"ok": false, "first": false, "events": []}
			var first := SiteDungeonSave._add(st["delve_marks"], "supply:L%02d" % lv)
			return {"ok": true, "first": first, "events": ["supplies_found"] if first else []}
		"delve_fall":
			var a: Dictionary = arg if arg is Dictionary else {"outcome": String(arg)}
			var outcome := String(a.get("outcome", ""))
			if not ((DelveSettings.doc().get("defeat", {}) as Dictionary).get("wake", {}) as Dictionary).has(outcome):
				return {"ok": false, "first": false, "events": []}
			var n := mini(falls(save, slot, site_id) + 1, MAX_FALLS)
			SiteDungeonSave._add(st["delve_marks"], "fall:%02d:%s" % [n, outcome])
			var sh := save._site(site_id)
			if not sh.has("delve_falls"):
				sh["delve_falls"] = []
			SiteDungeonSave._add(sh["delve_falls"], "s%03d:%02d:%s" % [slot, n, outcome])
			return {"ok": true, "first": n == 1, "events": ["fell"], "fall_n": n}
	return {"ok": false, "first": false, "events": []}


static func falls(save: SiteDungeonSave, slot: int, site_id: String) -> int:
	if save == null:
		return 0
	var n := 0
	for m: Variant in save.slot_state(slot, site_id).get("delve_marks", []):
		if String(m).begins_with("fall:"):
			n += 1
	return n


## Every fall the place remembers, whoever fell.
static func place_falls(save: SiteDungeonSave, site_id: String) -> int:
	return (save.site_state(site_id).get("delve_falls", []) as Array).size() if save != null else 0


static func has_supply(save: SiteDungeonSave, slot: int, site_id: String, level: int) -> bool:
	return save != null and (save.slot_state(slot, site_id).get("delve_marks", []) as Array).has("supply:L%02d" % level)


## The records a fall fires (ValleySession._emit_site_dungeon_hook_records' shapes): the journal entry and a deed on
## the notice feed; plus the rumour, kept in the slot's quest log at the settlement nearest the mouth. Returns the
## number dispatched.
static func after(session: Object, slot: int, site_id: String, plan: Dictionary, near: Dictionary, res: Dictionary, arg: Variant) -> int:
	if not bool(res.get("ok", false)) or not (res.get("events", []) as Array).has("fell") or not (arg is Dictionary):
		return 0
	var a: Dictionary = arg
	var title := DelveSettings.fill(String(DelveSettings.text().get("deed_title", "{site}")), {site = String(a.get("site", "")) if String(a.get("site", "")) != "" else SiteDungeonStory.name(plan, near)})
	var sid := SiteDungeonStory._near_id(near)
	var recs: Array = [
		{"op": "add_journal", "args": {"kind": "dungeon", "title": title, "body": String(a.get("journal", ""))}},
		{"call": "push_deed", "kind": "Defeat", "ctx": {"settlement_id": sid, "importance": 0.6, "player_caused": true,
			"is_actor": false, "site_id": site_id, "text": String(a.get("journal", "")), "tick": 0, "event_id": 0}},
	]
	var n := 0
	if session != null and session.has_method(&"_emit_site_dungeon_hook_records"):
		n = int(session.call(&"_emit_site_dungeon_hook_records", slot, recs, site_id, 40 + int(res.get("fall_n", 1))))
	var log: Variant = session.get(&"quest_log") if session != null else null
	if log is Object and String(a.get("rumour", "")) != "" and sid != 0:
		var ch: Variant = session.get(&"chronicle")
		var tick := int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0
		if bool((log as Object).call(&"record_rumor", slot, {"rumor_id": "delve_fall_%s_%d" % [site_id, int(res.get("fall_n", 1))],
				"settlement_id": sid, "tick": tick, "text": String(a.get("rumour", ""))})):
			n += 1
	return n
