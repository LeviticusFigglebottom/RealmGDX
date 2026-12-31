class_name DbBossTalk
extends RefCounted
## Cloud DB item 2: what the towns say of the bosses (docs/cloud/db/BOSSES.md). Asked under "Rumours?" in a talk
## (ValleyRumours._talk_choice, one line after the teller's own), at most one boss line an ask:
##   1. a region boss (the dragon) living near this town: its talk (DbBossRegion), or a raid, or the price of tribute;
##   2. a boss settled lately (slain, or another way out), told in the town nearest it: the town's line for how it ended;
##   3. a boss whose weakness is told about (`weakness.from` has "rumour") that this player has not heard: the
##      teller's rumour of it, and the player learns it (site_dungeon_progress "boss_learn" "rumour", over the bus).
## The town nearest a site goes first; one teller tells the same boss all day (RealmRng on the day and the teller).
## No nodes, no theme nouns; the words are the theme's (boss_text.json).

const KEY := 0x0B07A


## The roster's sites with a boss: [{site_id, plan, near, card}], sorted by site id.
static func sites(session: Object) -> Array:
	var out: Array = []
	var r: Variant = session.get(&"site_dungeon_roster") if session != null else null
	if not (r is Dictionary):
		return out
	var plans: Dictionary = (r as Dictionary).get("plans_by_site_id", {})
	var nears: Dictionary = (r as Dictionary).get("near_by_site_id", {})
	var ids := plans.keys()
	ids.sort()
	for id: Variant in ids:
		var c := DbBossBook.card(plans[id], nears.get(id, {}))
		if not c.is_empty():
			out.append({site_id = String(id), plan = plans[id], near = nears.get(id, {}), card = c})
	return out


const FALLEN_DAYS := 30               # so long the nearest town speaks of it


## What the nearest town says of the lord of `s` (a row of `sites`), slain by the sword no longer than FALLEN_DAYS ago; "" else.
static func fallen(session: Object, s: Dictionary) -> String:
	var save := SiteDungeonSave.of(session) if session != null else null
	var dh: Variant = session.get(&"deed_history") if session != null else null
	if save == null or not dh is Array or int(save.site_state(String(s.site_id)).get("boss_slain", 0)) == 0 or not save.boss_end_tags(String(s.site_id)).is_empty():
		return ""
	for i in range((dh as Array).size() - 1, -1, -1):
		var h: Dictionary = dh[i] if dh[i] is Dictionary else {}
		if String(h.get("site_id", "")) == String(s.site_id) and String(h.get("deed_kind", "")) in ["site_dungeon_boss_slain", "site_dungeon_boss_named_slain"]:
			return DbBossBook.line(s.card, "fallen/town") if DbBossEnd.tick(session) - int(h.get("tick", 0)) <= FALLEN_DAYS * DbBossEnd.TICKS_PER_DAY else ""
	return ""


## One boss line for `slot` from teller `teller_id` in the town `settlement_id`, or {} when there is nothing to say.
## {text, site_id, learnt (bool), kind: region | ended | fallen | rumour}. With `learn` the rumour is learnt over the bus.
static func tell(session: Object, slot: int, settlement_id: int, teller_id: String, learn := true) -> Dictionary:
	var save := SiteDungeonSave.of(session) if session != null else null
	if save == null:
		return {}
	var all := sites(session)
	if all.is_empty():
		return {}
	var day := DbBossEnd.today(session)
	# this town's sites first
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ha := 0 if SiteDungeonStory._near_id(a.near) == settlement_id else 1
		var hb := 0 if SiteDungeonStory._near_id(b.near) == settlement_id else 1
		return ha < hb or (ha == hb and String(a.site_id) < String(b.site_id)))
	var pick := RealmRng.draw_int_range(day, teller_id.hash() & 0x7fffffff, RealmRng.STREAM_CNT_TEXT, KEY, 0, 0, 0x7fff)
	# 1. a region boss alive near here
	for s: Dictionary in all:
		var c: Dictionary = s.card
		if bool(c.region) and SiteDungeonStory._near_id(s.near) == settlement_id:
			var line := DbBossRegion.talk(session, s, day, pick)
			if line != "":
				return {text = line, site_id = String(s.site_id), learnt = false, kind = "region"}
	# 2. a boss settled: how it ended
	for s: Dictionary in all:
		var st := save.site_state(String(s.site_id))
		var tags: Array = st.get("boss_end", [])
		var c2: Dictionary = s.card
		if not tags.is_empty() and not String(tags[0]).begins_with("sealed@") and SiteDungeonStory._near_id(s.near) == settlement_id and pick % 2 == 0:
			return {text = DbBossBook.line(c2, "endings/%s/talk" % String(tags[0])), site_id = String(s.site_id), learnt = false, kind = "ended"}
	for s: Dictionary in all:                                  # ... or that the sword ended it
		if SiteDungeonStory._near_id(s.near) == settlement_id and (pick % 2 == 0 or bool((s.card as Dictionary).region)):
			var f := fallen(session, s)
			if f != "":
				return {text = f, site_id = String(s.site_id), learnt = false, kind = "fallen"}
	# 3. a weakness told about
	var cands: Array = []
	for s: Dictionary in all:
		var c3: Dictionary = s.card
		var from: Array = ((c3.def as Dictionary).get("weakness", {}) as Dictionary).get("from", [])
		var st3 := save.site_state(String(s.site_id))
		if not from.has("rumour") or int(st3.get("boss_slain", 0)) != 0 or save.boss_settled(String(s.site_id)):
			continue
		if save.boss_known(slot, String(s.site_id)).has("rumour"):
			continue
		cands.append(s)
	if cands.is_empty():
		return {}
	var home := cands.filter(func(s: Dictionary) -> bool: return SiteDungeonStory._near_id(s.near) == settlement_id)
	var pool: Array = home if not home.is_empty() else cands
	var s4: Dictionary = pool[pick % pool.size()]
	var c4: Dictionary = s4.card
	var text := (DbBossBook.line(c4, "weakness/rumour") + " " + SiteTrophy.worn(s4.plan, String(c4.id))).strip_edges()      # and what he wears that is worth having
	if learn and session.has_method(&"submit_sim_command"):
		session.call(&"submit_sim_command", slot, &"site_dungeon_progress", {site_id = String(s4.site_id), action = "boss_learn", arg = "rumour"})
	return {text = text, site_id = String(s4.site_id), learnt = save.boss_known(slot, String(s4.site_id)).has("rumour"), kind = "rumour"}
