class_name SiteAfterLive
extends RefCounted
## Life after a site dungeon, in the live world (docs/cloud/db/AFTER.md): SiteAfter's model over the session. Duck
## typed on the session (`site_dungeon_roster`, `chronicle`, `world_seed`); the state is saved with the site dungeons
## (SiteDungeonSave.after: DUNG[255] `after`, written only when a site has a row). Small hooks call it:
##   on_progress     ValleySession.record_site_dungeon_progress: a pack slain in a site left half done makes a row
##                   "entered"; a site cleared makes a row "cleared" (or sends newcomers' hold back to cleared)
##   on_days         ValleySession.advance_world_days (each midnight the clock rolls, each journey): the days since
##                   the last one run SiteAfter.step_day (catch_up_days at most); each change acts on the site's
##                   save state (looted: the reward rooms emptied; reinforced / haunted / retaken: the packs stand
##                   again, the boss with them, the site no longer cleared) and its plan (new occupants)
##   overlay_roster  the roster's plans as the rows have them (ValleySession.ensure_site_dungeon_roster,
##                   ValleySiteDungeons.roster): idempotent, reverts a plan whose row is gone (a load)
##   stale           ValleySiteDungeons.prefetch: a level built from a plan the site has since changed from is built
##                   again (never under a player standing in it)
##   mouth_note / banner_line / talk_decorate   what the player sees and hears: the prompt at the mouth, the line in
##                   the first room's banner, one line in a town's talk (bounded: one a conversation, talk.per_day a
##                   day for each player slot, each change told talk.repeats times, only changes of the last
##                   talk.fresh_days days)
## No player singletons: every per-player answer takes a player slot. No global RNG.

const TICKS_PER_DAY := 1440
const TALK_META := &"site_after_talk"


static func save_of(session: Object) -> SiteDungeonSave:
	return SiteDungeonSave.of(session) if session != null else null


static func today(session: Object) -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	if ch is Object and (ch as Object).has_method(&"get_tick"):
		return int((ch as Object).call(&"get_tick")) / TICKS_PER_DAY
	return 0


static func _wseed(session: Object) -> int:
	var v: Variant = session.get(&"world_seed") if session != null else null
	return int(v) if v != null else 1


## The rows of `save` (site_id -> row), made if need be.
static func rows(save: SiteDungeonSave) -> Dictionary:
	if not (save.after.get("sites") is Dictionary):
		save.after["sites"] = {}
	return save.after["sites"]


static func row(session: Object, site_id: String) -> Dictionary:
	var save := save_of(session)
	if save == null or not (save.after.get("sites") is Dictionary):
		return {}
	return ((save.after.sites as Dictionary).get(site_id, {}) as Dictionary)


static func _roster(session: Object) -> Dictionary:
	var r: Variant = session.get(&"site_dungeon_roster") if session != null else null
	return r if r is Dictionary else {}


## The plan of `site_id` before any change (the roster's own), {} when the roster has none.
static func base_plan(roster: Dictionary, site_id: String) -> Dictionary:
	var base: Dictionary = roster.get("after_base", {})
	if base.has(site_id):
		return base[site_id]
	return (roster.get("plans_by_site_id", {}) as Dictionary).get(site_id, {})


## What the model needs to know of a site: its kind, who holds it, who could move in, what is left in it, who lives
## near. `site_id` must be in the roster.
static func context(roster: Dictionary, save: SiteDungeonSave, site_id: String, r: Dictionary = {}) -> Dictionary:
	var plan := base_plan(roster, site_id)
	var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	var st := save.site_state(site_id)
	var looted: Array = st.get("rewards_looted", [])
	var reward_left := false
	for rw: Variant in (plan.get("mission", {}) as Dictionary).get("rewards", []):
		if rw is Dictionary and not looted.has(String((rw as Dictionary).get("room", ""))):
			reward_left = true
	var TH := SiteDungeonPlanner.theme_kinds()
	var known: Dictionary = TH.get("factions", {})
	var kind := String(plan.get("kind", ""))
	var holder := String(r.get("faction", "")) if String(r.get("faction", "")) != "" else String(plan.get("faction", ""))
	var kf: Dictionary = ((TH.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("factions", {})
	return {
		site_id = site_id, kind = kind, faction = holder,
		newcomers = SiteAfter.newcomers(kind, holder, kf, known),
		haunt_ok = known.has(String(SiteAfter.theme().get("haunt_faction", ""))),
		reward_left = reward_left,
		unburied = (st.get("packs_slain", []) as Array).size() >= int(SiteAfter.cap("unburied_min_slain")),
		near_town = String(near.get("name", "")) != "",
		big = int(plan.get("tier", 1)) >= 4,
	}


# ------------------------------------------------------------------ hooks

## ValleySession.record_site_dungeon_progress's hook (`out` its answer). Returns {} or {row, cleared: {...}}.
static func on_progress(session: Object, site_id: String, action: String, out: Dictionary) -> Dictionary:
	if session == null or not bool(out.get("ok", false)) or site_id == "":
		return {}
	var save := save_of(session)
	if save == null or not (_roster(session).get("plans_by_site_id", {}) as Dictionary).has(site_id):
		return {}
	var rs := rows(save)
	var d := today(session)
	var res := {}
	if "cleared" in (out.get("events", []) as Array):
		res["cleared"] = SiteAfter.on_cleared(rs, site_id, d)
	elif action == "slay" and bool(out.get("first", false)):
		if not SiteAfter.on_entered(rs, site_id, d):
			return {}
	else:
		return {}
	if not save.after.has("day"):
		save.after["day"] = d
	res["row"] = (rs.get(site_id, {}) as Dictionary).duplicate()
	overlay_roster(session, _roster(session))
	return res


## ValleySession.advance_world_days's hook: the days from the last one handled to today (at most catch_up_days).
## Returns the changes made, in order.
static func on_days(session: Object) -> Array:
	var save := save_of(session)
	if save == null or not (save.after.get("sites") is Dictionary) or (save.after.sites as Dictionary).is_empty():
		return []
	var roster := _roster(session)
	if (roster.get("plans_by_site_id", {}) as Dictionary).is_empty():
		return []
	var t := today(session)
	var last := int(save.after.get("day", t))
	if t <= last:
		return []
	var first := maxi(last + 1, t - int(SiteAfter.cap("catch_up_days")) + 1)
	var rs := rows(save)
	var wseed := _wseed(session)
	var all: Array = []
	for d in range(first, t + 1):
		var ctxs := {}
		for id: Variant in rs.keys():
			if (roster.plans_by_site_id as Dictionary).has(id):
				ctxs[id] = context(roster, save, String(id), rs[id])
		var ch := SiteAfter.step_day(rs, ctxs, d, wseed)
		for c: Dictionary in ch:
			_act(save, base_plan(roster, String(c.site_id)), c)
			c["day"] = d
		all.append_array(ch)
	save.after["day"] = t
	if not all.is_empty():
		overlay_roster(session, roster)
	return all


## The states in which somebody else than before holds a place (SiteAfter's other hostile one, "reinforced", is the old people with friends).
const NEWCOMERS := ["retaken", "haunted"]

## What a change does to the place for everyone (SiteDungeonSave's shared state of the site).
static func _act(save: SiteDungeonSave, plan: Dictionary, c: Dictionary) -> void:
	var sid := String(c.site_id)
	var st: Dictionary = save._site(sid)
	if String(c.to) == "looted":
		for rw: Variant in SitePosts.rewards(plan):
			if rw is Dictionary:
				SiteDungeonSave._add(st.rewards_looted, String((rw as Dictionary).get("room", "")))
	elif SiteAfter.is_hostile(String(c.to)):
		st.packs_slain = []
		st.erase(SiteDungeonSave.BODIES)
		st.boss_slain = 0
		st.cleared = 0
		if String(c.to) in NEWCOMERS:            # (others hold it now: that the old lord was let go is no news of theirs)
			st.erase("boss_end")
			st.erase("boss_phase")
		SitePostsSave.forget(st)


## The roster's plans as the rows have them (SiteAfter.overlay_plan); a plan whose row is gone goes back to the
## roster's own. Idempotent and cheap (a key per row). Returns `roster`.
static func overlay_roster(session: Object, roster: Dictionary) -> Dictionary:
	var plans: Variant = roster.get("plans_by_site_id", null)
	if not (plans is Dictionary):
		return roster
	var save := save_of(session)
	var rs: Dictionary = (save.after.get("sites", {}) as Dictionary) if save != null else {}
	var base: Dictionary = roster.get("after_base", {})
	for id: Variant in base.keys():
		if not rs.has(id):
			(plans as Dictionary)[id] = base[id]
			base.erase(id)
	for id: Variant in rs.keys():
		if not (plans as Dictionary).has(id):
			continue
		var want := SiteAfter.key_of(rs[id])
		var cur: Dictionary = (plans as Dictionary)[id]
		if String(cur.get("after_key", "")) == want:
			continue
		if not base.has(id):
			base[id] = cur
		(plans as Dictionary)[id] = SiteAfter.overlay_plan(base[id], rs[id])
	if not base.is_empty():
		roster["after_base"] = base
	return roster


## ValleySiteDungeons.prefetch's hook: true when the level standing in `slot` was built from a plan the site has
## since changed from and no player stands in it (it is then built again from the new one).
static func stale(sd: Object, slot: int, site: Dictionary) -> bool:
	var slots: Dictionary = sd.get(&"slots")
	if not slots.has(slot) or is_same((slots[slot] as Dictionary).get("plan", null), site.get("plan", null)):
		return false
	var w: Variant = sd.get(&"world")
	if w is Object and (w as Object).get(&"players") is Array:
		for a: Variant in (w as Object).get(&"players"):
			if a is Node3D and is_instance_valid(a) and ValleyWorld.in_dungeon((a as Node3D).global_position) \
					and ValleyWorld.dungeon_slot_at((a as Node3D).global_position) == slot:
				return false
	return true


# ------------------------------------------------------------------ what the player sees and hears

static func _fill(tpl: String, session: Object, site_id: String, r: Dictionary) -> String:
	if tpl == "":
		return ""
	var roster := _roster(session)
	var plan := base_plan(roster, site_id)
	var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	var fac := String(r.get("faction", ""))
	if fac == "":
		fac = String(plan.get("faction", ""))
	var ST := SiteDungeonStory.text()
	var fname := String(((ST.get("factions", {}) as Dictionary).get(fac, {}) as Dictionary).get("name", fac.replace("_", " ")))
	var kname := String(((ST.get("kinds", {}) as Dictionary).get(String(plan.get("kind", "")), {}) as Dictionary).get("name", ""))
	if String(near.get("name", "")) == "":                 # no named place near it: nothing is said of one
		tpl = tpl.replace(", near {near}", "").replace(" near {near}", "")
	var s := tpl.replace("{site}", SiteDungeonStory.name(plan, near)).replace("{near}", String(near.get("name", "")) if String(near.get("name", "")) != "" else String((SiteAfter.theme().get("text", {}) as Dictionary).get("nobody_near", ""))) \
		.replace("{faction}", fname).replace("{kind}", kname)
	return _sentences(s)


## Each sentence begins with a capital ("the drowned" opens a sentence as "The drowned").
static func _sentences(s: String) -> String:
	var out := ""
	var up := true
	for i in s.length():
		var ch := s.substr(i, 1)
		out += ch.to_upper() if up and ch != " " else ch
		if ch != " ":
			up = ch in [".", "!", "?"]
	return out


## The text of `part` (mouth | banner | talk) for a row: the who's own when it has one, else the state's.
static func _text(r: Dictionary, part: String) -> Variant:
	var TX: Dictionary = SiteAfter.theme().get("text", {})
	var w := String(r.get("who", ""))
	var wt: Dictionary = (TX.get("who", {}) as Dictionary).get(w, {}) if w != "" else {}
	if wt.has(part):
		return wt[part]
	return ((TX.get("state", {}) as Dictionary).get(String(r.get("state", "")), {}) as Dictionary).get(part, "")


## A few words for the mouth's prompt ("miners work it again"), "" when nothing changed there.
static func mouth_note(session: Object, site_id: String) -> String:
	var r := row(session, site_id)
	if r.is_empty():
		return ""
	var t := _fill(String(_text(r, "mouth")), session, site_id, r)
	return t.substr(0, 1).to_lower() + t.substr(1) if t != "" else ""


## The prompt at a mouth with what changed there: "[E] Go down into the X (miners work it again)".
static func mouth_prompt(session: Object, site_id: String, prompt: String) -> String:
	var n := mouth_note(session, site_id)
	return prompt if n == "" else "%s (%s)" % [prompt, n]


## The line the first room's banner adds: what the place has become since ("" when nothing changed).
static func banner_line(session: Object, site_id: String) -> String:
	var r := row(session, site_id)
	if r.is_empty() or (int(r.get("gen", 0)) == 0 and int(r.get("clears", 0)) <= 1):
		return ""
	return _fill(String(_text(r, "banner")), session, site_id, r)


static func _talk_state(session: Object, d: int) -> Dictionary:
	var m: Variant = session.get_meta(TALK_META) if session.has_meta(TALK_META) else null
	if not (m is Dictionary) or int((m as Dictionary).get("day", -1)) != d:
		var told: Dictionary = (m as Dictionary).get("told", {}) if m is Dictionary else {}
		m = {day = d, said = {}, told = told}
		session.set_meta(TALK_META, m)
	return m


## One more telling of `key` to this player, and what it was before (put_back).
static func _tells(ts: Dictionary, player_slot: int, key: String) -> void:
	var was := int((ts.told as Dictionary).get(key, 0))
	ts["last"] = [player_slot, key, was]
	ts.told[key] = was + 1
	ts.said[player_slot] = int((ts.said as Dictionary).get(player_slot, 0)) + 1


## A greeting carries one thing more (TalkMenu). Was this town's word offered (`offered`) and had to give way (`shown`)? Then it is not told: the next
## one he speaks to has it again. As PlaceWord.put_back does it (Y, 1 January 2027). True when it was put back.
static func put_back(session: Object, offered: Array, shown: Array) -> bool:
	var ours := func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "site_after" and l.has("site_id")
	if planted_lost or session == null or not offered.any(ours) or shown.any(ours):
		return false
	var ts := _talk_state(session, today(session))
	var last: Array = ts.get("last", [])
	if last.size() != 3:
		return false
	ts.erase("last")
	if int(last[2]) <= 0:
		(ts.told as Dictionary).erase(String(last[1]))
	else:
		ts.told[String(last[1])] = int(last[2])
	ts.said[int(last[0])] = maxi(0, int((ts.said as Dictionary).get(int(last[0]), 0)) - 1)
	return true


static var planted_lost := false         # (test: what had to give way counts as told, as until 1 January 2027)


## The site news a town tells `player_slot` today ({} when none or the day's share is said): the freshest change
## not yet told talk.repeats times, a site near `town` first. Records the telling.
static func news(session: Object, player_slot: int, town := "") -> Dictionary:
	var save := save_of(session)
	if save == null or not (save.after.get("sites") is Dictionary) or (save.after.sites as Dictionary).is_empty():
		return {}
	var TK: Dictionary = SiteAfter.rules().get("talk", {})
	var d := today(session)
	var ts := _talk_state(session, d)
	if int((ts.said as Dictionary).get(player_slot, 0)) >= int(TK.get("per_day", 3)):
		return {}
	for s: Dictionary in DbBossTalk.sites(session) if town != "" else []:      # the nearest village first speaks of the lord who fell, once
		var fk := "fell|%d|%s" % [player_slot, String(s.site_id)]
		if String((s.near as Dictionary).get("name", "")) != town or (ts.told as Dictionary).has(fk):
			continue
		var words := DbBossTalk.fallen(session, s)
		if words != "":
			_tells(ts, player_slot, fk)
			return {site_id = String(s.site_id), state = "fallen", who = "", text = words, his = true}
	var roster := _roster(session)
	var best: Array = []      # [times told, not near this town, -since, -gen, site_id, told key]: the least told first
	for id: Variant in (save.after.sites as Dictionary).keys():
		var r: Dictionary = save.after.sites[id]
		if String(r.state) == "entered" or d - int(r.since) > int(TK.get("fresh_days", 8)):
			continue
		var tk := "%d|%s|%d|%d" % [player_slot, String(id), int(r.gen), int(r.clears)]
		if int((ts.told as Dictionary).get(tk, 0)) >= int(TK.get("repeats", 2)):
			continue
		var near := String(((roster.get("near_by_site_id", {}) as Dictionary).get(id, {}) as Dictionary).get("name", ""))
		var here := 0 if (town != "" and near == town) else 1
		best.append([int((ts.told as Dictionary).get(tk, 0)), here, -int(r.since), -int(r.gen), String(id), tk])
	if best.is_empty():
		return {}
	best.sort()
	var pick: Array = best[0]
	var sid := String(pick[4])
	var r2: Dictionary = save.after.sites[sid]
	var pool: Variant
	if String(r2.state) == "cleared" and String(r2.prev) != "" and SiteAfter.is_hostile(String(r2.prev)):
		pool = (SiteAfter.theme().get("text", {}) as Dictionary).get("cleared_again", [])
	else:
		pool = _text(r2, "talk")
	if not (pool is Array) or (pool as Array).is_empty():
		return {}
	var n := int((ts.told as Dictionary).get(pick[5], 0))
	if int(pick[1]) == 0 and not (ts.told as Dictionary).has("thing|" + String(pick[5])):       # the nearest village first speaks of what he took from its lord
		var thing := SiteTrophy.town_line(session, player_slot, sid)
		if thing != "":
			_tells(ts, player_slot, "thing|" + String(pick[5]))
			return {site_id = sid, state = String(r2.state), who = String(r2.who), text = thing, his = true}
	var i := RealmRng.draw_int_range(_wseed(session), RealmRng.hash_string("site_after_talk|" + sid), RealmRng.STREAM_CNT_TEXT, int(r2.since), int(r2.gen), 0, (pool as Array).size() - 1)
	var line := _fill(String((pool as Array)[(i + n) % (pool as Array).size()]), session, sid, r2)
	if line == "":
		return {}
	_tells(ts, player_slot, pick[5])
	return {site_id = sid, state = String(r2.state), who = String(r2.who), text = line, his = String(r2.state) == "cleared"}


## ResidentTalk._show's hook: on opening, one line of site news in the speaker's mouth (kind "site_after").
static func talk_decorate(talk: Object, out: Dictionary, opening: bool) -> Dictionary:
	if not opening or bool(out.get("closed", false)) or int(out.get("npc", 0)) == 0:
		return out
	var host: Variant = talk.call(&"host_node") if talk.has_method(&"host_node") else null
	var session: Variant = (host as Object).get(&"session") if host is Object and is_instance_valid(host) else null
	if not (session is Object):
		return out
	var town := String((session as Object).call(&"settlement_name")) if (session as Object).has_method(&"settlement_name") else ""
	var nw := news(session as Object, int(talk.get(&"player_slot")), town)
	if nw.is_empty():
		return out
	var lines: Array = out.get("lines", [])
	# what he did himself (a lord down, a place emptied) is told to his face and never dropped (TalkMenu HIS); what others made of it is news
	lines.append({who = int(out.npc), text = String(nw.text), kind = "site_after", site_id = String(nw.site_id)}.merged({his = true} if bool(nw.get("his", false)) else {}))
	out["lines"] = lines
	return out
