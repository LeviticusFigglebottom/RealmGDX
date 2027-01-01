class_name DbBossEnd
extends RefCounted
## Cloud DB item 2: what is kept of a boss fight's end, whichever way it went (docs/cloud/db/BOSSES.md).
##
##   apply(...)     an ending other than the sword (bargain, rest, trick, starve, spare, free, leave): checked (the
##                  weakness known where the ending needs it, the coin in the one purse), saved in SiteDungeonSave
##                  (`boss_end`: the ending, for everyone; the boss pack dealt with; a forfeited hoard emptied), the coin
##                  moved through ValleySurfaces (the one purse), and recorded: the deed history (the Worldline page,
##                  saved with the journey), a NoticeFeed deed and a journal entry in the theme's words.
##   on_events(...) after any site_dungeon_progress: a named boss slain is written into the deed history by name; a
##                  region boss (the dragon) slain is news in every town of the roster (a journal line for the slayer,
##                  and the towns' talk changes: DbBossRegion).
## Called from ValleySession.record_site_dungeon_progress (actions "boss_learn" and "boss_end"); no nodes.

const TICKS_PER_DAY := 1440


static func today(session: Object) -> int:
	return tick(session) / TICKS_PER_DAY


static func tick(session: Object) -> int:
	if session != null and session.has_method(&"_current_chronicle_tick"):
		return int(session.call(&"_current_chronicle_tick"))
	return 0


## The coin in `slot`'s one purse (ValleySurfaces), -1 when there is none.
static func purse(session: Object, slot: int) -> int:
	var surf: Variant = session.get(&"surfaces") if session != null else null
	if surf == null or not (surf as Object).has_method(&"coin_of") or not bool((surf as Object).call(&"has_player", slot)):   # theme-lint: ok (ValleySurfaces / session API names)
		return -1
	var p: Variant = session.get(&"purse")   # theme-lint: ok (ValleySurfaces / session API names)
	if p != null and (p as Object).has_method(&"reconcile"):
		(p as Object).call(&"reconcile", slot)
	return int((surf as Object).call(&"coin_of", slot))   # theme-lint: ok (ValleySurfaces / session API names)


static func _move_coin(session: Object, slot: int, delta: int) -> void:
	if delta == 0:
		return
	var surf: Variant = session.get(&"surfaces")
	if surf != null and (surf as Object).has_method(&"credit_coin"):   # theme-lint: ok (ValleySurfaces / session API names)
		(surf as Object).call(&"credit_coin", slot, delta)   # theme-lint: ok (ValleySurfaces / session API names)
	var p: Variant = session.get(&"purse")   # theme-lint: ok (ValleySurfaces / session API names)
	if p != null and (p as Object).has_method(&"reconcile"):
		(p as Object).call(&"reconcile", slot)


## `slot` settles `site_id`'s boss by ending `ending_id` (or "starved": a sealed boss has died). `phase`: the fight's
## phase when it was offered (an ending with from_phase waits for it). Returns SiteDungeonSave's {ok, first, events}
## plus {why, line, cost_cp}.
static func apply(session: Object, save: SiteDungeonSave, slot: int, site_id: String, ending_id: String, plan: Dictionary,
		near: Dictionary = {}, phase := 99) -> Dictionary:
	var c := DbBossBook.card(plan, near)
	if c.is_empty() or save == null:
		return {ok = false, first = false, events = [], why = "no_boss", line = ""}
	if ending_id == "starved":
		var rs := save.end_boss(slot, site_id, "starved", String(c.pack_key), false, "", plan)
		if bool(rs.ok):
			_record(session, slot, c, {"id": "starved", "kind": "starve"}, "starved", DbBossBook.line(c, "sealed_line"))
		rs["why"] = "" if bool(rs.ok) else "not_sealed"
		rs["line"] = ""
		return rs
	var f := DbBossFight.new(c.def)
	f.phase = phase
	var e := f.ending(ending_id)
	if e.is_empty():
		return {ok = false, first = false, events = [], why = "no_such_ending", line = ""}
	var known := not save.boss_known(slot, site_id).is_empty()
	var coin := purse(session, slot)
	var why := f.ending_why(e, known, coin if coin >= 0 else 0)
	if why != "":
		return {ok = false, first = false, events = [], why = why, line = ""}
	var result := String(e.get("result", "gone"))
	var tag := "sealed@%d" % today(session) if result == "sealed" else ending_id
	var forfeit := String(c.room) if bool(e.get("forfeit_reward", false)) else ""
	var res := save.end_boss(slot, site_id, tag, String(c.pack_key), result == "slain", forfeit, plan)
	if not bool(res.ok):
		res["why"] = "already_settled"
		res["line"] = ""
		return res
	if forfeit != "":
		SiteLootBook.mark_boss(save, site_id, -1)   # the hoard is forfeit: the loot part grants no boss hoard (-1: nobody took it)
	var cost := int(e.get("cost_cp", 0))
	_move_coin(session, slot, -cost)
	var line := DbBossBook.line(c, "endings/%s/done" % ending_id, {"cost": str(absi(cost))})
	_record(session, slot, c, e, tag, ("%s %s" % [line, place_says(plan, near, ending_id)]).strip_edges())
	res["why"] = ""
	res["line"] = line
	res["cost_cp"] = cost
	return res


## How it stands with the lord of `plan`'s place, for whoever has to answer to it (MQ's errands, docs/cloud/mq/LEDGER_ERRANDS.md). It only reads:
##   {site_id, lord: whether the place has one, how: "" (he is up) | "slain" | "gone" | "sealed" (he starves in there, no end yet),
##    tag: the ending it came to ("" for the sword alone), by: the player slots that had a hand in it, cleared: the whole place is empty,
##    took_cp: coppers he was given to let the lord go (bosses.json, an ending whose `cost_cp` is below nothing), 0 for any other way}
static func ended_in(save: SiteDungeonSave, plan: Dictionary) -> Dictionary:
	var sid := String(plan.get("site_id", ""))
	var pk := DbBossBook.boss_pack(plan)
	var out := {site_id = sid, lord = not pk.is_empty(), how = "", tag = "", by = [], cleared = false, took_cp = 0}
	if save == null or sid == "":
		return out
	var st := save.site_state(sid)
	out.cleared = int(st.get("cleared", 0)) != 0
	var sealed := false
	var held := String((((save.after.get("sites", {}) as Dictionary).get(sid, {})) as Dictionary).get("state", "")) in SiteAfterLive.NEWCOMERS
	for t: Variant in save.boss_end_tags(sid) if not held else []:      # (a save from before 1 January 2027 may still have the old lord's ending beside the newcomers)
		if String(t).begins_with("sealed@"):
			sealed = true
		else:
			out.tag = String(t)
	if int(st.get("boss_slain", 0)) != 0:
		out.how = "slain"
	elif String(out.tag) != "":
		out.how = "gone"
		for e: Variant in DbBossBook.pick(plan).get("endings", []):
			if String((e as Dictionary).get("id", "")) == String(out.tag):
				out.took_cp = maxi(0, -int((e as Dictionary).get("cost_cp", 0)))
	elif sealed:
		out.how = "sealed"
	if out.how in ["slain", "gone"] and not pk.is_empty():
		var key := SiteDungeonSave.pack_key(pk)
		for sl: Variant in save.slots.keys():
			if (save.slot_state(int(sl), sid).get("packs_slain", []) as Array).has(key):
				(out.by as Array).append(int(sl))
		(out.by as Array).sort()
	return out


static func ended(session: Object, site_id: String) -> Dictionary:
	var roster: Variant = session.get(&"site_dungeon_roster") if session != null else null
	var plans: Dictionary = (roster as Dictionary).get("plans_by_site_id", {}) if roster is Dictionary else {}
	return ended_in(SiteDungeonSave.of(session) if session != null else null, plans.get(site_id, {"site_id": site_id}))


## What a place laid out by hand has to say of how it ended there (its words' `journal_end_<ending>`, "slain" for his fall), "" for nothing.
static func place_says(plan: Dictionary, near: Dictionary, ending: String) -> String:
	var said := SitePreset.word(plan, "journal_end_" + ending)
	return SiteDungeonStory._resolve(said, SiteDungeonStory.context(plan, near)) if said != "" else ""


## The deed history (Worldline), a NoticeFeed deed and a journal entry for an ending.
static func _record(session: Object, slot: int, c: Dictionary, e: Dictionary, tag: String, line: String) -> void:
	var eid := String(e.get("id", ""))
	var deed_line := DbBossBook.line(c, "endings/%s/deed" % eid, {"cost": str(absi(int(e.get("cost_cp", 0))))})
	_history(session, {
		"tick": tick(session), "slot": slot, "settlement_id": int(c.get("near_id", 0)), "deed_kind": "site_dungeon_boss_ending",
		"source": "db_bosses", "site_id": String(c.site_id), "boss_id": String(c.id), "boss_name": String(c.name),
		"named": bool(c.named), "ending": eid, "tag": tag, "text": deed_line,
	})
	var kinds: Dictionary = (DbBossBook.rules().get("endings", {}) as Dictionary).get("deed", {})
	var dk := String(kinds.get(String(e.get("kind", "")), ""))
	var recs: Array = []
	var ctx := {"settlement_id": 0, "importance": 0.85, "player_caused": true, "is_actor": true, "site_id": String(c.site_id),
		"text": _cap(deed_line if deed_line != "" else line), "tick": 0, "event_id": 0}
	if dk != "":
		recs.append({"call": "push_deed", "kind": dk, "ctx": ctx})
	if line != "":
		recs.append({"op": "add_journal", "args": {"kind": "dungeon", "title": String(c.name).capitalize() if not bool(c.named) else String(c.name), "body": _cap(line)}})
	_emit(session, slot, recs, String(c.site_id), 40)


## After a site_dungeon_progress: a named boss slain goes into the deed history by name; a region boss slain is news.
static func on_events(session: Object, slot: int, site_id: String, events: Array, plan: Dictionary, near: Dictionary = {}) -> int:
	if not events.has("boss_slain") or plan.is_empty():
		return 0
	var c := DbBossBook.card(plan, near)
	if c.is_empty():
		return 0
	var n := 0
	if bool(c.named) or bool(c.region):
		_history(session, {
			"tick": tick(session), "slot": slot, "settlement_id": 0, "deed_kind": "site_dungeon_boss_named_slain",
			"source": "db_bosses", "site_id": site_id, "boss_id": String(c.id), "boss_name": String(c.name), "named": bool(c.named),
			"region": bool(c.region), "text": DbBossBook.line(c, "slain_deed"),
		})
		n += 1
	else:                                                  # one without a name is remembered all the same (DbBossTalk asks for the day)
		_history(session, {
			"tick": tick(session), "slot": slot, "settlement_id": 0, "deed_kind": "site_dungeon_boss_slain",
			"source": "db_bosses", "site_id": site_id, "boss_id": String(c.id), "boss_name": String(c.name), "named": false,
			"region": false, "text": _cap(DbBossBook.line(c, "slain_deed_unnamed")),
		})
	n += record_in_sim(session, slot, c)
	var said := place_says(plan, near, "slain")
	if said != "":
		n += _emit(session, slot, [{"op": "add_journal", "args": {"kind": "dungeon", "title": SiteDungeonStory.journal_title(plan, near), "body": _cap(said)}}], site_id, 42)
	if bool(c.region):
		var news := DbBossBook.line(c, "region_slain")
		n += _emit(session, slot, [{"op": "add_journal", "args": {"kind": "dungeon", "title": String(c.name), "body": _cap(news)}},
			{"call": "push_deed", "kind": "Kill", "ctx": {"settlement_id": 0, "importance": 1.0, "player_caused": true, "is_actor": true,
				"site_id": site_id, "text": _cap(news), "tick": 0, "event_id": 0}}], site_id, 41)
	return n


static func _history(session: Object, entry: Dictionary) -> void:
	var dh: Variant = session.get(&"deed_history") if session != null else null
	if dh is Array:
		(dh as Array).append(entry)


static func _emit(session: Object, slot: int, recs: Array, site_id: String, salt: int) -> int:
	if session != null and session.has_method(&"_emit_site_dungeon_hook_records") and not recs.is_empty():
		return int(session.call(&"_emit_site_dungeon_hook_records", slot, recs, site_id, salt))
	return 0


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


## A named (or region) boss slain live goes into the one boss engine (BossEncounterSim, game/monsters/bosses): its
## Chronicle deed (submit_deed), its triumph notice, and its relic minted into the slayer's ItemLedger (claim_relic,
## provenance: the boss's name and place). One relic a boss; the hoard itself is the loot part's. Returns 1 when
## recorded.
static func record_in_sim(session: Object, slot: int, c: Dictionary) -> int:
	var arch := String((c.def as Dictionary).get("sim_archetype", ""))
	if arch == "" or session == null or not session.has_method(&"ensure_boss_sim"):
		return 0
	var sim: Variant = session.call(&"ensure_boss_sim", slot)
	if sim == null:
		return 0
	(sim as Object).set(&"told_by_the_place", true)      # (one card says it all when a lord falls: DbBossLive._finish)
	var out := _in_sim(session, slot, c, sim as Object, arch)
	(sim as Object).set(&"told_by_the_place", false)
	return out


## What he carried away of the lord of `site_id` that has a name of its own ("" for nothing).
static func relic_of(session: Object, site_id: String) -> String:
	var dh: Variant = session.get(&"deed_history") if session != null else null
	for i in range((dh as Array).size() - 1, -1, -1) if dh is Array else []:
		var e: Variant = (dh as Array)[i]
		if e is Dictionary and String((e as Dictionary).get("deed_kind", "")) == "site_dungeon_boss_relic" and String(e.get("site_id", "")) == site_id:
			return String(e.get("relic", "")) if bool(e.get("ok", false)) else ""
	return ""


static func _in_sim(session: Object, slot: int, c: Dictionary, sim: Object, arch: String) -> int:
	var ch: Variant = session.get(&"chronicle")
	var epithet := String(c.name).trim_prefix(String(c.given)).strip_edges()
	var r: Dictionary = (sim as Object).call(&"record_live_kill", "site:" + String(c.site_id), arch, String(c.name),
		epithet if epithet != "" else String(c.name), String(c.place), slot, ch, tick(session))
	if not bool(r.get("ok", false)):
		return 0
	var m9: Variant = session.get(&"m9_world")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 != null else null
	var relic_name := String(((sim as Object).call(&"get_boss", int(r.boss_id)) as Dictionary).get("relic_blueprint_name", ""))
	# one of a kind in the world: the loot part's uniques registry is asked first (a name already taken is not minted)
	var free := relic_name == "" or SiteLoot.claim_unique(session, relic_name, "site:" + String(c.site_id))
	if free and led is ItemLedger and (led as ItemLedger).is_slot_active(slot):
		var cr: Dictionary = (sim as Object).call(&"claim_relic", slot, int(r.boss_id), led, ch)
		_history(session, {"tick": tick(session), "slot": slot, "settlement_id": 0, "deed_kind": "site_dungeon_boss_relic", "source": "db_bosses",
			"site_id": String(c.site_id), "boss_name": String(c.name), "relic": relic_name, "relic_item_id": int(cr.get("relic_item_id", 0)), "ok": bool(cr.get("ok", false))})
	return 1


## The loot part's find (SiteLoot.after_progress's answer): a lore find whose catalogue row has `book_teaches` (a boss
## body id) teaches `slot` the weakness of every roster boss of that body, as a record. Its line goes into the find's
## lines. Returns how many bosses were learnt.
static func on_finds(session: Object, slot: int, found: Dictionary) -> int:
	var save := SiteDungeonSave.of(session) if session != null else null
	if save == null:
		return 0
	var cat := SiteLootCatalog.get_default()
	var n := 0
	for f_v: Variant in found.get("finds", []):
		var f: Dictionary = f_v if f_v is Dictionary else {}
		if String(f.get("cls", "")) != "lore":
			continue
		var teaches := String(cat.row("lore", String(f.get("id", ""))).get("book_teaches", ""))  # theme-lint: ok (the loot catalogue's field name)
		if teaches == "":
			continue
		for s: Dictionary in DbBossTalk.sites(session):
			var c: Dictionary = s.card
			if String(c.species) != teaches or int(save.site_state(String(s.site_id)).get("boss_slain", 0)) != 0:
				continue
			if bool(save.learn_boss(slot, String(s.site_id), "record").get("first", false)):
				n += 1
				if found.get("lines") is Array:
					(found.lines as Array).append(DbBossBook.line(c, "learnt_toast", {"known": DbBossBook.line(c, "weakness/known")}))
	return n
