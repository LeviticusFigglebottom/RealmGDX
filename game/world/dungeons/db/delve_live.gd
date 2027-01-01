class_name DelveLive
extends RefCounted
## The delve settings in the living valley (docs/cloud/db/DIFFICULTY.md, REACH.md "## Difficulty"): the few calls the
## valley makes, each one line at its hook, so the logic stays here.
##   profile_for_world(world)       ValleySiteDungeons.prefetch: the journey's setting and the players going down
##   mouth_line(lv, entrance)       LivingValley.interact_prompt: the reading under "[E] Go down into ..." at a mouth
##   on_level(lv)                   LivingValley._site_level_visited: the setting's supplies on a level reached first
##   fall_story(lv, valley_plan)    LivingValley._wake_from_defeat: a fall below becomes the place's story ({} above)
##   after_fall(lv, done)           ... then: out by the mouth, the toast, the fall recorded over the bus
##   seed_rumours(session, slot, settlement_id)  SettlementTalk._news: the town tells how dangerous its dungeon is
## Everything reads the journey's overrides (JourneyKnobs.overrides_of): the knob absent, the default setting.

const _JK := preload("res://core/journey_knobs.gd")
const _VD := preload("res://scenes/valley/valley_defeat.gd")


## The journey's delve profile with `players`: the player slots of the session (they go down together), 1..4.
static func profile_for_world(world: Object) -> Dictionary:
	var session: Variant = world.get(&"session") if world != null else null
	var p := setting_of(session as Object if session is Object else null)
	p["players"] = players_of(session as Object if session is Object else null)
	if session is Object:
		var q := SiteLoot.quiets(session as Object)
		if not q.is_empty():
			p = p.duplicate()
			p["quiet"] = q
	return p


## The journey's delve profile (its overrides, else its saved journey record: a Continued journey keeps it).
static func setting_of(session: Object) -> Dictionary:
	var ov := _JK.overrides_of(session) if session != null else {}
	var j: Variant = session.get(&"journey") if session != null else null
	return DelveSettings.profile(DelveSettings.id_of_session(ov, j))


static func players_of(session: Object) -> int:
	var gs: Variant = session.get(&"game_session") if session != null else null
	if gs is Object and (gs as Object).has_method(&"active_slot_ids"):
		return clampi(((gs as Object).call(&"active_slot_ids") as Array).size(), 1, 4)
	return 1


## The best weapon skill level of `slot` (0 when unknown).
static func skill_of(session: Object, slot: int) -> int:
	var pw: Variant = session.get(&"progression") if session != null else null
	var ws: Variant = (pw as Object).get(&"weapon_skills") if pw is Object else null
	if not (ws is Object) or not (ws as Object).has_method(&"get_all_skills"):
		return 0
	var best := 0
	var all: Variant = (ws as Object).call(&"get_all_skills", slot)
	if all is Dictionary:
		for f: Variant in (all as Dictionary).values():
			if f is Dictionary:
				best = maxi(best, int((f as Dictionary).get("level", 0)))
	return best


## How the weapon in his hand wounds (cut, pierce, crush): a dagger is little to the dead and to stone. "" when he has none.
static func arm_of(session: Object, slot: int) -> String:
	var gear := PlayerGear.of(session, slot) if session != null else null
	if gear == null or not gear.active():
		return ""
	var lo := WeaponLoadoutController.new(slot)
	gear.sync_loadout(lo)
	return DungeonBestiary._dtype_of(lo.get_active_moveset()) if lo.is_armed() else ""


## The reading of the dungeon behind `e` (a RegionDesign entrance) for the player of `lv`: {} when it has no plan.
static func reading_at(lv: Node, e: Dictionary) -> Dictionary:
	var world: Variant = lv.get(&"world") if lv != null else null
	if not (world is Object):
		return {}
	var sd: Variant = (world as Object).get(&"site_dungeons")
	if not (sd is ValleySiteDungeons):
		sd = ValleySiteDungeons.new(world as Node3D)   # the roster reader alone (nothing is built or mounted)
	var site := (sd as ValleySiteDungeons).site_for_slot(int(e.get("slot", 0)))
	if site.is_empty():
		return {}
	var session: Object = lv.get(&"session")
	var prof := profile_for_world(world as Object)
	return DelveDanger.reading(site.plan, prof, int(prof.players), skill_of(session, int(lv.get(&"local_slot"))), SiteDungeonStory.name(site.plan, site.get("near", {})), arm_of(session, int(lv.get(&"local_slot"))))


## The line under the mouth's prompt ("" when the mouth has no planned dungeon).
static func mouth_line(lv: Node, e: Dictionary) -> String:
	_seen(lv, e)
	var r := reading_at(lv, e)
	var line := String(r.get("line", ""))
	if line == "":
		return ""
	var host: Variant = lv.get(&"valley_gear")
	var gear: Variant = (host as Object).get(&"gear") if is_instance_valid(host) else null
	var larder := larder_word(gear as PlayerGear) if gear is PlayerGear else ""
	if larder != "" and bool(r.get("calm", false)):      # (nothing there to warn him of: then his stores are worth the sign's row)
		line = DelveDanger.told(String(r.danger_line), String((DelveSettings.text().get("larder", {}) as Dictionary).get(larder, "")), String(r.size_row))
	return "\n" + line


## Whoever stands before a mouth and reads its name knows of the place (SitePreset.heard); asked every frame, written once.
static func _seen(lv: Node, e: Dictionary) -> void:
	var sid := String(e.get("id", ""))
	if sid == "" or String(lv.get_meta(&"db_seen_mouth", "")) == sid:
		return
	lv.set_meta(&"db_seen_mouth", sid)
	heard_of_site(lv, sid)


## Somebody has told the local player of the place of site `sid`, or he has stood before it.
static func heard_of_site(lv: Node, sid: String) -> void:
	var session: Variant = lv.get(&"session")
	if not (session is Object):
		return
	var roster: Variant = (session as Object).get(&"site_dungeon_roster")
	var plan: Dictionary = (roster as Dictionary).get("plans_by_site_id", {}).get(sid.trim_prefix("entrance_"), {}) if roster is Dictionary else {}      # (a mouth is "entrance_site_4", its plan "site_4")
	if not plan.is_empty():
		SitePreset.heard(session as Object, int(lv.get(&"local_slot")), plan)


## What the mouth says of his stores while he can still turn back: "none" (nothing that feeds or mends him), "in_pack" (he
## has some and none of it on the quick bar, where one key would reach it), "" (all is well, nothing said).
static func larder_word(gear: PlayerGear) -> String:
	if not gear.active() or QuickBar.first_use(gear, true) != 0:
		return ""
	for s: Dictionary in gear.stacks():
		if QuickBar.feeds_or_mends(s["item"] as ItemModel):
			return "in_pack"
	return "none"


# ------------------------------------------------------------------ supplies

## The things the setting leaves on `level` of a place of `levels` levels: [[thing, count], ...].
static func cache_of(profile: Dictionary, level: int, levels: int) -> Array:
	var sup: Dictionary = profile.get("supplies", {})
	var out: Array = []
	for row: Variant in sup.get("per_level", []):
		out.append((row as Array).duplicate())
	if level == levels - 1:
		for row: Variant in sup.get("deepest", []):
			out.append((row as Array).duplicate())
	return out


## The level the player of `lv` has just reached: the first time (over the bus, once a level per player) the setting's
## supplies there go into his pack (PlayerGear.take_new: the one ItemLedger, as a chest's things do) and are told.
## Returns {ok, first, names}.
static func on_level(lv: Node) -> Dictionary:
	var slot := int(lv.call(&"site_dungeon_slot_here"))
	var world: Object = lv.get(&"world")
	var session: Object = lv.get(&"session")
	if slot < 0 or world == null or session == null:
		return {"ok": false}
	var st: Dictionary = (world.get(&"site_dungeons") as ValleySiteDungeons).state(slot)
	if st.is_empty():
		return {"ok": false}
	var level := int(st.level)
	var levels := (st.plan.levels as Array).size()
	var cache := cache_of(profile_for_world(world), level, levels) + SitePreset.stores(st.plan, level)
	if cache.is_empty():
		return {"ok": true, "first": false, "names": []}
	var ps := int(lv.get(&"local_slot"))
	var sent: Dictionary = session.call(&"submit_sim_command", ps, &"site_dungeon_progress", {site_id = String(st.site_id), action = "delve_supply", arg = level})
	var res: Dictionary = sent.get("result", sent)
	if not bool(res.get("first", false)):
		return {"ok": bool(res.get("ok", false)), "first": false, "names": []}
	var names := grant(session, ps, cache, "%s|L%d" % [String(st.site_id), level])
	var hud: Variant = lv.get(&"hud")
	if hud is Object and not names.is_empty() and not bool((st.plan as Dictionary).get("quiet", false)):
		var key := "supplies_deepest" if level == levels - 1 and level > 0 and (profile_for_world(world).supplies.get("per_level", []) as Array).is_empty() else "supplies"
		(hud as Object).call(&"show_toast", DelveSettings.fill(String(DelveSettings.text().get(key, "{items}")), {items = ", ".join(names)}))
	return {"ok": true, "first": true, "names": names}


## A dressing, a draught or food found below is to hand: on the first free cell of the quick bar, when none of its kind is
## there yet (played by keys: he bled out told "no dressing on your quick bar" with two rolls of it in his pack). The cell
## it took, or 0.
static func to_hand(gear: PlayerGear, iid: int) -> int:
	var it := gear.item(iid)
	if it == null or not GearCatalog.use_of(it) in ["eat", "drink", "bind"]:
		return 0
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var there := gear.item(int(gear.quick(c).get("item_id", 0)))
		if there != null and there.base_id.trim_prefix("kit.") == it.base_id.trim_prefix("kit."):
			return 0
	return gear.quick_add(iid)


## Makes the things of `cache` for `slot` and puts them in his pack. Returns their names ("2 x Roll of bandages").
static func grant(session: Object, slot: int, cache: Array, key: String) -> Array[String]:
	var names: Array[String] = []
	var gear := PlayerGear.of(session, slot)
	var m9: Variant = session.get(&"m9_world")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	if gear == null or not (led is ItemLedger) or not (session is ValleySession):
		return names
	var who := RealmRng.hash_string(key) & 0x7FFFFFFFFFFF
	var ctx := GearMaker.context(session as ValleySession, who, "poor")
	var salt := 0
	for row: Array in cache:
		var got := 0
		var title := ""
		for k in int(row[1]):
			salt += 1
			var c := ctx.duplicate()
			c["salt"] = salt
			var it := GearMaker.make((led as ItemLedger).data, String(row[0]), c, {})
			if it == null:
				continue
			it.owner_of_record = 0
			var took := gear.take_new(it, false)
			if bool(took.get("ok", false)):
				got += 1
				title = GearCatalog.title(it)
				to_hand(gear, int(took.get("item_id", 0)))
		if got > 0:
			names.append(title if got == 1 else "%d x %s" % [got, title])
	return names


# ------------------------------------------------------------------ falling below

## The story of a fall in the site level the player of `lv` stands in, merged into the valley's plan `vp`
## (ValleyDefeat.resolve's): {} when he is not in a site level (the valley's own defeat stands).
static func fall_story(lv: Node, vp: Dictionary) -> Dictionary:
	var slot := int(lv.call(&"site_dungeon_slot_here"))
	if slot < 0:
		return {}
	var world: Object = lv.get(&"world")
	var session: Object = lv.get(&"session")
	var st: Dictionary = (world.get(&"site_dungeons") as ValleySiteDungeons).state(slot)
	if st.is_empty():
		return {}
	var ps := int(lv.get(&"local_slot"))
	var companion := ""
	var pw: Variant = session.get(&"progression")
	var cp: Variant = (pw as Object).get(&"companion_party") if pw is Object else null
	if cp is CompanionParty and (cp as CompanionParty).has_slot(ps):
		for m: Dictionary in (cp as CompanionParty).get_party(ps):
			if String(m.get("name", "")) != "":
				companion = String(m["name"])
				break
	var surf: Variant = session.get(&"surfaces")
	var coin := int((surf as Object).call(&"coin_of", ps)) if surf is Object and (surf as Object).has_method(&"coin_of") else 0   # theme-lint: ok (the purse's method name)
	var bound := SettlementEntrances.bound_for(lv)
	var site := SiteDungeonStory.name(st.plan, st.near)      # one place, one name: the banner's, as it reads in a sentence
	var near := String(bound.get("near", (st.near as Dictionary).get("name", "")))
	var fall := DelveDefeat.resolve(profile_for_world(world), st.plan, {
		enabled = _VD.enabled_outcomes(_JK.overrides_of(session)), companion = companion, coin = coin,
		falls = DelveRecord.falls(SiteDungeonSave.of(session), ps, String(st.site_id)), site = site, near = near})
	fall["site_id"] = String(st.site_id)
	fall["site"] = site
	return DelveDefeat.merge(vp, fall)


## After the valley carried out a fall's plan (`done`, ValleyDefeat.apply's result): the hero is taken out by the
## mouth he went in by, the story is told, and the fall goes over the bus into the save and the world's memory.
static func after_fall(lv: Node, done: Dictionary) -> void:
	var f: Dictionary = done.get("delve", {})
	if f.is_empty():
		return
	if bool(lv.get(&"_in_dungeon")):
		var slot := int(lv.call(&"site_dungeon_slot_here"))
		lv.call(&"action_toggle_dungeon", true)    # out by the mouth gone in by (restoring: no toast, no autosave)
		var sd: Variant = (lv.get(&"world") as Object).get(&"site_dungeons")
		if slot >= 0 and sd is ValleySiteDungeons:
			(sd as ValleySiteDungeons).left(slot, true)    # hours have gone by: all of them are back at their places
	var session: Object = lv.get(&"session")
	session.call(&"submit_sim_command", int(lv.get(&"local_slot")), &"site_dungeon_progress", {site_id = String(f.site_id),
		action = "delve_fall", arg = {outcome = String(f.outcome), text = String(f.text), journal = String(f.journal),
		rumour = String(f.rumour), site = String(f.site)}})


# ------------------------------------------------------------------ the town's talk

## The settlement `settlement_id`'s people know the dungeons near them: once per player, one rumour each (how big, how
## dangerous for him, in the setting of the journey) into his quest log there, where SettlementReasons.news_for finds
## it. Returns how many were new.
static func seed_rumours(session: Object, slot: int, settlement_id: int) -> int:
	if session == null or settlement_id == 0:
		return 0
	var roster: Variant = session.get(&"site_dungeon_roster")
	var log: Variant = session.get(&"quest_log")
	if not (roster is Dictionary) or not (log is Object):
		return 0
	var nears: Dictionary = (roster as Dictionary).get("near_by_site_id", {})
	var plans: Dictionary = (roster as Dictionary).get("plans_by_site_id", {})
	var ids := nears.keys()
	ids.sort()
	var prof := setting_of(session)
	var players := players_of(session)
	var skill := skill_of(session, slot)
	var ch: Variant = session.get(&"chronicle")
	var tick := int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0
	var n := 0
	for sid: Variant in ids:
		var near: Dictionary = nears[sid]
		if SiteDungeonStory._near_id(near) != settlement_id or not plans.has(sid):
			continue
		var r := DelveDanger.reading(plans[sid], prof, players, skill, _town_name(plans[sid], near))
		if String(r.rumour) == "":
			continue
		SitePreset.heard(session, slot, plans[sid])          # no place is on his page before it is spoken of
		for line: Variant in SitePreset.words(plans[sid], "rumours"):
			(log as Object).call(&"record_rumor", slot, {"rumor_id": "laid_%s_%d" % [String(sid), String(line).hash() & 0xffff], "settlement_id": settlement_id,
				"tick": tick, "text": SiteDungeonStory._resolve(String(line), SiteDungeonStory.context(plans[sid], near))})
		if bool((log as Object).call(&"record_rumor", slot, {"rumor_id": "delve_read_%s" % String(sid), "settlement_id": settlement_id,
				"tick": tick, "text": String(r.rumour)})):
			n += 1
	return n


## How a town names its dungeon: by the name it bears everywhere, and where it lies ("Padruig's Hall, by Draunbrook,", "the Old Comb";
## theme `rumour_site`).
static func _town_name(plan: Dictionary, near: Dictionary) -> String:
	var own := SiteDungeonStory.name(plan, near)
	var town := String(near.get("name", ""))
	if town == "" or own.contains(town):
		return own
	return DelveSettings.fill(String(DelveSettings.text().get("rumour_site", "{name}")), {name = own, near = town})
