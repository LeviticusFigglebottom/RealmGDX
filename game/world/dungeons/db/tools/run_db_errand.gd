extends "res://world/dungeons/db/tests/test_db_after_reach.gd"
## An errand of the Ledger's page of places (SiteDungeonModel.take_errand), played from the page to the thanks, and everything printed that the
## player gets to read of it: for DB's rows of the table of all quests (docs/cloud/db/TASKS_DB.md). A probe, not a test: it judges nothing.
## The places are cleared over the CommandBus; nobody fights. N places, those nearest to the start first.
## godot --headless --path game --script res://world/dungeons/db/tools/run_db_errand.gd [-- --n=3]

var said: Array = []


func _entries(lv: LivingValley) -> Array:
	return (lv.session.surfaces.player_state(lv.local_slot).get("journal", []) as Array).duplicate(true)


func _play(lv: LivingValley) -> void:
	var me := lv.local_slot
	var n := 3
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = a.get_slice("=", 1).to_int()
	var theirs: Callable = lv.hud.shown_hook          # (the valley counts its lines there: it goes on doing so)
	lv.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if theirs.is_valid():
			theirs.call(t)
	var model := SiteDungeonModel.new(lv.session, me)
	var cards := model.site_cards(16)
	print("ERRAND the page offers %d places on the first day, before he has spoken with anybody" % cards.size())
	var ents: Array = lv.world.region.design.entrances.filter(func(e: Dictionary) -> bool:
		if int(e["slot"]) <= 0:
			return false
		if lv.world.site_dungeons == null or lv.world.site_dungeons.site_for_slot(int(e["slot"])).is_empty():
			lv.world.prefetch_site_dungeon(int(e["slot"]))      # (a place stands only once somebody comes near)
		return lv.world.site_dungeons != null and not lv.world.site_dungeons.site_for_slot(int(e["slot"])).is_empty())
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).length() < (b["mouth"] as Vector2).length())
	for e: Dictionary in ents.slice(0, n):
		var slot := int(e["slot"])
		var site := lv.world.site_dungeons.site_for_slot(slot)
		var sid := String(site.site_id)
		var of_page := model.site_cards(64).filter(func(c: Dictionary) -> bool: return String(c.get("site_id", "")) == sid)
		print("ERRAND ---- %s, slot %d, %.0f m off, reason %s; on the page: %s" % [sid, slot, (e["mouth"] as Vector2).length(), str((site.plan as Dictionary).get("reason", (site.plan as Dictionary).get("purpose", "?"))), str(not of_page.is_empty())])
		if of_page.is_empty():
			continue
		print("ERRAND   the page says: %s | %s" % [str(of_page[0].get("title", "")), str(of_page[0].get("lines", []))])
		var purse := int(lv.session.surfaces.coin_of(me))
		var j0 := _entries(lv).size()
		said.clear()
		var r := model.take_errand(sid)
		await _frames(60)
		print("ERRAND   taken: ok %s; on the screen: %s; journal: %s" % [str(r.get("ok", false)), str(said), str(_entries(lv).slice(j0))])
		said.clear()
		j0 = _entries(lv).size()
		await _clear(lv, e, slot)
		await _frames(240)
		print("ERRAND   cleared; on the screen: %s; journal: %s; purse %d -> %d" % [str(said), str(_entries(lv).slice(j0)), purse, int(lv.session.surfaces.coin_of(me))])
		var town := String((site.near as Dictionary).get("name", ""))
		print("ERRAND   in %s they say: %s" % [town if town != "" else "no town", str(SiteAfterLive.news(lv.session, me, town).get("text", "nothing"))])
	lv.hud.shown_hook = theirs
