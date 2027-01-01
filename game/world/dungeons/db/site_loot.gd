class_name SiteLoot
extends RefCounted
## Cloud DB part 3, loot worth the trip (docs/cloud/db/LOOT.md): the live side. What a site dungeon's reward room or
## boss gives a player, through ItemLedger commands only (SiteLootGrant: add_site_find, return_keepsake) and the one
## purse (ValleyPurse.reconcile after each), with the world's memory in SiteLootBook (uniques and keepsakes found are
## gone from the world; boss hoards once per site). Hooks, each one line in its host:
##   ValleySession.record_site_dungeon_progress -> after_progress   a reward room opened, a boss slain
##   ValleySiteDungeons.use_point               -> tool_steps       the key ring and the grapnel open new ways
##   LivingValley.site_dungeon_interact          -> on_reward        the find said; a chart's site goes on the map
##   LivingValley._site_level_visited            -> lantern          the lantern shows the level's hidden ways
##   ValleyTalk._decorate / _scene_choice        -> talk_decorate / talk_choice   a keepsake goes home
##   PlayerGear.turned                           -> ward             a set worn together
## Per player slot; no singletons; RealmRng only (the manifest, SiteLootRoller).

const TICKS_PER_DAY := 1440
const JOURNAL_KIND := &"dungeon"
const MENU_PREFIX := "keepsake:"

static var _manifests: Dictionary = {}


static func manifest_of(session: Object, plan: Dictionary) -> Dictionary:
	var seed_v := int(session.get(&"world_seed")) if session != null and session.get(&"world_seed") != null else 1
	var key := "%s|%d|%s|%d|%s" % [String(plan.get("site_id", "")), seed_v, String(plan.get("kind", "")), int(plan.get("tier", 1)), String(plan.get("faction", ""))]
	if not _manifests.has(key):
		if _manifests.size() > 64:
			_manifests.clear()
		_manifests[key] = SiteLootRoller.manifest(plan, seed_v, SiteLootCatalog.get_default())
	return _manifests[key]


static func ledger_of(session: Object, slot: int) -> ItemLedger:
	var m9: Object = session.get(&"m9_world") if session != null else null
	var led: ItemLedger = m9.get(&"item_ledger") as ItemLedger if m9 != null else null
	if led == null:
		return null
	if not led.is_slot_active(slot):
		led.on_join_slot(slot, _person_of(session, slot), led.current_tick)
	return led


static func _person_of(session: Object, slot: int) -> int:
	var gs: Object = session.get(&"game_session") if session != null else null
	var sls: Object = gs.get(&"slots") if gs != null else null
	if sls != null and sls.has_method(&"person_of"):
		var pid := int(sls.call(&"person_of", slot))
		if pid > 0:
			return pid
	return 1000 + slot


static func _day(session: Object) -> int:
	if session != null and session.has_method(&"_current_chronicle_tick"):
		return int(session.call(&"_current_chronicle_tick")) / TICKS_PER_DAY
	return 0


static func _fill(tpl: String, vals: Dictionary) -> String:
	var s := tpl
	for k: Variant in vals.keys():
		s = s.replace("{%s}" % String(k), str(vals[k]))
	return s


# ------------------------------------------------------------------ the one registry of uniques taken

## The catalogue unique id behind `id_or_name` (an id, or a unique's name, case and spaces ignored), "" when none.
static func unique_id(id_or_name: String) -> String:
	var cat := SiteLootCatalog.get_default()
	var u := cat.section("uniques")
	if u.has(id_or_name):
		return id_or_name
	var want := id_or_name.strip_edges().to_lower()
	for id: String in SiteLootCatalog._ids(u):
		if String((u[id] as Dictionary).get("name", "")).to_lower() == want:
			return id
	return ""


static func _unique_key(id_or_name: String) -> String:
	var id := unique_id(id_or_name)
	return id if id != "" else "name:" + id_or_name.strip_edges().to_lower()


## API for other parts (the bosses part's `boss_claim_relic`): true when the unique (a catalogue id, a catalogue
## unique's name, or any other named one-of-a-kind thing by its name) has been taken anywhere in the world.
static func unique_taken(session: Object, id_or_name: String) -> bool:
	var save := SiteDungeonSave.of(session)
	return save != null and id_or_name.strip_edges() != "" and SiteLootBook.is_taken(save, _unique_key(id_or_name))


## API for other parts: claims a unique for the world before it is minted. False when it was already taken (do not
## mint it: it exists already); true when claimed now. `where`: a site id or any short tag (saved, for the record).
static func claim_unique(session: Object, id_or_name: String, where: String) -> bool:
	var save := SiteDungeonSave.of(session)
	if save == null or id_or_name.strip_edges() == "":
		return false
	var key := _unique_key(id_or_name)
	if SiteLootBook.is_taken(save, key):
		return false
	SiteLootBook.take(save, key, where)
	return true


# ------------------------------------------------------------------ the find

## record_site_dungeon_progress hook: the first opening of a reward room gives its slice of the manifest; the boss
## slain (or its room opened first) gives the boss hoard, once per site. {} when the site has no plan (the old path
## stands), else {ok, room, finds: [{cls, id, item_id, name}], item_ids, cp, goods, lines, boss}.
static func after_progress(session: Object, slot: int, site_id: String, action: String, arg: Variant, plan: Dictionary, res: Dictionary) -> Dictionary:
	if plan.is_empty() or not bool(res.get("ok", false)):
		return {}
	var cat := SiteLootCatalog.get_default()
	var save := SiteDungeonSave.of(session)
	if not cat.ok() or save == null:
		return {}
	var m := manifest_of(session, plan)
	var out := {}
	if action == "loot_reward" and bool(res.get("first", false)):
		var room := String(arg)
		if room != "" and room == String(m.get("boss_room", "")):
			out = _boss(session, slot, plan, m, save, cat)
		else:
			var laid: Dictionary = plan.get("laid", {})            # laid there by hand (DbBarrow's secret), else drawn
			out = _grant(session, slot, plan, laid[room] if laid.has(room) else SiteLootRoller.slice_for(m, room), save, cat)
		out["room"] = room
	if "boss_slain" in (res.get("events", []) as Array) and not SiteLootBook.boss_taken(save, site_id) and not (m.get("boss", {}) as Dictionary).is_empty():
		var b := _boss(session, slot, plan, m, save, cat)
		if out.is_empty():
			out = b
		else:
			_merge(out, b)
	if not out.is_empty():
		settle(session, slot)
	return out


## What the town pays when a place is cleared for the first time: for its lord, and for its peace, by the size of the place
## (loot_rules caps.bounty). A place that is on no roster pays what it always paid.
static func bounty_cp(plan: Dictionary, boss_slain: bool, cleared: bool) -> int:
	var B: Dictionary = SiteLootCatalog.get_default().caps().get("bounty", {})
	var row: Array = B.get(String(plan.get("size", "")), B.get("other", [150, 100]))
	return (int(row[0]) if boss_slain else 0) + (int(row[1]) if cleared else 0)


static func _boss(session: Object, slot: int, plan: Dictionary, m: Dictionary, save: SiteDungeonSave, cat: SiteLootCatalog) -> Dictionary:
	var site_id := String(plan.get("site_id", ""))
	if SiteLootBook.boss_taken(save, site_id):
		return {ok = true, finds = [], item_ids = [], cp = 0, goods = [], lines = [cat.text("boss_taken")], boss = true}
	var b: Dictionary = m.get("boss", {})
	var out := _grant(session, slot, plan, b, save, cat)
	if bool(out.get("ok", false)):
		SiteLootBook.mark_boss(save, site_id, slot)
		var bl := String(b.get("line", ""))
		if bl != "":
			(out.lines as Array).push_front(bl)
	out["boss"] = true
	return out


static func _merge(a: Dictionary, b: Dictionary) -> void:
	(a.finds as Array).append_array(b.get("finds", []))
	(a.item_ids as Array).append_array(b.get("item_ids", []))
	a.cp = int(a.cp) + int(b.get("cp", 0))
	(a.goods as Array).append_array(b.get("goods", []))
	(a.lines as Array).append_array(b.get("lines", []))
	a.boss = true


## Resolves a slice against the world and the player's pack, then grants it in one add_site_find command.
static func _grant(session: Object, slot: int, plan: Dictionary, sl: Dictionary, save: SiteDungeonSave, cat: SiteLootCatalog) -> Dictionary:
	var site_id := String(plan.get("site_id", ""))
	var out := {ok = true, finds = [], item_ids = [], cp = 0, goods = [], lines = [], boss = false}
	var led := ledger_of(session, slot)
	if led == null:
		out.ok = false
		return out
	if sl.is_empty() or ((sl.get("finds", []) as Array).is_empty() and int(sl.get("cp", 0)) <= 0 and (sl.get("goods", []) as Array).is_empty()):
		(out.lines as Array).append(cat.text("nothing"))
		return out
	var held := _held(led, slot)
	var finds: Array = []
	var taking := {}
	for f_v: Variant in sl.get("finds", []):
		var f: Dictionary = f_v
		var cls := String(f.cls)
		var tries: Array = [String(f.id)]
		tries.append_array(f.get("alts", []))
		var got := ""
		for id_v: Variant in tries:
			var id := String(id_v)
			if taking.has(id):
				continue
			if cls in ["unique", "keepsake"] and (SiteLootBook.is_taken(save, id) or (cls == "unique" and SiteLootBook.is_taken(save, _unique_key(String(cat.row("uniques", id).get("name", id)))))):
				continue
			if cls == "set" and (held.ids as Dictionary).has(id):
				continue
			if cls == "set" and id.split(":")[0] != String(f.id).split(":")[0]:
				continue
			if cls in ["lore", "relic"] and (held.ids as Dictionary).has(id):   # LOOT_TEN: a second one of the same is junk
				continue
			if cls == "tool" and (held.tools as Dictionary).has(String(cat.row("tools", id).get("tool", ""))):
				continue
			got = id
			break
		if got == "":
			if cls == "unique":
				(out.lines as Array).append(cat.text("gone_unique"))
			continue
		var g := {cls = cls, id = got}
		if cls == "history":                     # the thing with a true line: whose killing, read from the Chronicle now
			g = SiteHistory.find_for(session, site_id)
		if cls == "keepsake":
			var owner := _owner(session, cat.row("keepsakes", got))
			if owner.is_empty():
				continue
			g["owner"] = String(owner.key)
			g["_owner"] = owner
		if cls == "chart":
			var t := _chart_target(session, slot, site_id, save)
			if t.is_empty():
				continue
			g["chart_site"] = String(t.site)
			g["chart_name"] = String(t.name)
		taking[got] = true
		finds.append(g)
	var args_finds: Array = []
	for g: Dictionary in finds:
		var a := g.duplicate()
		a.erase("_owner")
		args_finds.append(a)
	var place := _place(session, plan)
	var r: Dictionary = led.submit_command(slot, "add_site_find", {site_id = site_id, room_id = String(sl.get("room", "")),
		place = place, finds = args_finds, cp = int(sl.get("cp", 0)), goods = (sl.get("goods", []) as Array).duplicate(true)})
	if not bool(r.get("ok", false)):
		out.ok = false
		out["error"] = String(r.get("error", ""))
		return out
	var purse: Object = session.get(&"purse")   # theme-lint: ok (ValleySession member name: the one purse)
	if purse != null:
		purse.call(&"reconcile", slot)
	var ids: Array = r.get("item_ids", [])
	var names: Array = r.get("names", [])
	var said: Array[String] = []
	for i in finds.size():
		var g: Dictionary = finds[i]
		var iid := int(ids[i]) if i < ids.size() else 0
		(out.finds as Array).append({cls = g.cls, id = g.id, item_id = iid, name = String(names[i]) if i < names.size() else ""})
		said.append(String(names[i]) if i < names.size() else String(g.id))
		match String(g.cls):
			"unique":
				SiteLootBook.take(save, String(g.id), site_id)
			"history":
				SiteHistory.mark_told(session, g, site_id)
				(out.lines as Array).append(SiteHistory.line_of(led.get_item(slot, iid)))
			"keepsake":
				SiteLootBook.take(save, String(g.id), site_id)
				var ow: Dictionary = g["_owner"]
				(SiteLootBook.slot(save, slot).promises as Dictionary)[String(g.id)] = {"owner": String(ow.key), "name": String(ow.name),
					"item": RealmRng.to_hex64(iid), "state": "open", "day": _day(session), "site": site_id}
				(out.lines as Array).append(_fill(cat.text("keepsake_hint"), {"owner": String(ow.name), "town": String(ow.town)}))
			"chart":
				SiteLootBook.add_to_list(save, slot, "charted", String(g.chart_site))
				(out.lines as Array).append(_fill(cat.text("chart_marked"), {"site": String(g.chart_name)}))
				(out.finds as Array).back()["chart_site"] = String(g.chart_site)
			"lore":
				var lr := cat.row("lore", String(g.id))
				_journal(session, slot, _fill(cat.text("lore_title"), {"name": String(lr.get("name", ""))}), String(lr.get("text", "")))
	out.item_ids = ids.duplicate()
	out.cp = int(r.get("cp", 0))
	out.goods = (r.get("goods", []) as Array).duplicate(true)
	if int(out.cp) > 0:
		said.append(_fill(cat.text("took_cp"), {"cp": int(out.cp)}))
	var gnames: Dictionary = cat.section("text").get("goods_names", {})
	var one: Dictionary = cat.section("text").get("goods_one", {})
	for gd: Dictionary in out.goods:
		if int(gd.count) == 1 and one.has(String(gd.id)):      # "a crate of tools", not "1 tools"
			said.append(String(one[String(gd.id)]))
			continue
		said.append("%d %s" % [int(gd.count), String(gnames.get(String(gd.id), String(gd.id).replace("_", " ")))])
	if not said.is_empty():
		(out.lines as Array).push_front(_fill(cat.text("took"), {"list": ", ".join(PackedStringArray(said))}))
	var dh: Variant = session.get(&"deed_history")
	if dh is Array:
		(dh as Array).append({"tick": int(session.call(&"_current_chronicle_tick")) if session.has_method(&"_current_chronicle_tick") else 0,
			"slot": slot, "deed_kind": "site_dungeon_loot_reward", "source": "db_loot", "site_id": site_id,
			"room": String(sl.get("room", "")), "item_ids": ids.duplicate(), "cp": int(out.cp)})
	return out


## What the slot holds already: {ids: {catalogue id: true}, tools: {tool: item id}}.
static func _held(led: ItemLedger, slot: int) -> Dictionary:
	var ids := {}
	var tools := {}
	var items: Dictionary = led.slot_state(slot).get("items", {})
	for iid: Variant in items.keys():
		var m := SiteLootGrant.meta(items[iid] as ItemModel)
		if m.is_empty():
			continue
		ids[String(m.get("id", ""))] = true
		if String(m.get("tool", "")) != "":
			tools[String(m.tool)] = int(iid)
	return {ids = ids, tools = tools}


## The author's line for tool `tool` when what holds it is a relic ("" for a plain tool: the catalogue's own line).
static func _relic_line(session: Object, slot: int, tool: String) -> String:
	var led := ledger_of(session, slot)
	var it := led.get_item(slot, int((_held(led, slot).tools as Dictionary).get(tool, 0))) if led != null else null
	var m := SiteLootGrant.meta(it)
	return String(SiteLootCatalog.get_default().find_row(String(m.get("cls", "unique")), String(m.get("id", ""))).get("tool_line", "")) if String(m.get("cls", "")) in ["unique", "trophy"] else ""


## The share of a harm `what` (fire, water, stones, gaze, dark) that is left to `slot` with a lord's thing in the pack that
## spares him some of it (1.0 without; for dark, 0.0 = he sees). A lord's own blows are never lessened.
static func spare_k(session: Object, slot: int, what: String) -> float:
	var led := ledger_of(session, slot)
	if led == null or not led.is_slot_active(slot):
		return 1.0
	var k := 1.0
	var items: Dictionary = led.slot_state(slot).get("items", {})
	for iid: Variant in items.keys():
		var sp: Variant = SiteLootGrant.meta(items[iid] as ItemModel).get("spares", null)
		if sp is Dictionary and String((sp as Dictionary).get("what", "")) == what:
			k = minf(k, clampf(float((sp as Dictionary).get("k", 1.0)), 0.0, 1.0))
	return k


## Relics that quiet some dwellers, of every player going down: [{species [ids], mult}] (DelveLive.profile_for_world ->
## DelveWits.tune: such a body notices a hero at that share of its distance).
static func quiets(session: Object) -> Array:
	var out: Array = []
	var gs: Variant = session.get(&"game_session") if session != null else null
	var here: Array = (gs as Object).call(&"active_slot_ids") as Array if gs is Object and (gs as Object).has_method(&"active_slot_ids") else [0]
	for sv: Variant in here:
		var slot := int(sv)
		var led := ledger_of(session, slot)
		if led == null:
			continue
		var items: Dictionary = led.slot_state(slot).get("items", {})
		for iid: Variant in items.keys():
			var q: Variant = SiteLootGrant.meta(items[iid] as ItemModel).get("quiet", null)
			if q is Dictionary:
				out.append(q)
	return out


## How much more a meal feeds `slot` with a relic that feeds in the pack (1.0 without).
static func meal_k(led: ItemLedger, slot: int) -> float:
	var k := 1.0
	if led != null and led.is_slot_active(slot):
		var items: Dictionary = led.slot_state(slot).get("items", {})
		for iid: Variant in items.keys():
			k = maxf(k, float(SiteLootGrant.meta(items[iid] as ItemModel).get("feeds", 1.0)))
	return clampf(k, 1.0, 2.0)


static func holds_tool(session: Object, slot: int, tool: String) -> bool:
	var led := ledger_of(session, slot)
	return led != null and (_held(led, slot).tools as Dictionary).has(tool)


static func _or(a: String, b: String) -> String:
	return a if a != "" else b


static func _place(session: Object, plan: Dictionary) -> String:
	var near: Dictionary = (session.call(&"ensure_site_dungeon_roster").get("near_by_site_id", {}) as Dictionary).get(String(plan.get("site_id", "")), {}) \
		if session != null and session.has_method(&"ensure_site_dungeon_roster") else {}
	var t := SiteDungeonStory.title_name(plan, near) if not plan.is_empty() else ""
	return t if t != "" else String(plan.get("site_id", ""))


## The first owner of a keepsake alive in the town's people: {key, id, name, town} or {}.
static func _owner(session: Object, krow: Dictionary) -> Dictionary:
	var deeds: Object = session.get(&"deeds") if session != null else null
	if deeds == null:
		return {}
	var store: Object = deeds.call(&"ensure")
	for key_v: Variant in krow.get("owners", []):
		var pid := int(deeds.call(&"person_by_key", String(key_v)))
		if pid != 0:
			var town := String(session.call(&"settlement_name", int(session.get(&"active_settlement_id")))) if session.has_method(&"settlement_name") else ""
			return {key = String(key_v), id = pid, name = String(store.call(&"display_name", pid)) if store != null else String(key_v), town = town}
	return {}


## Another site of the roster the slot has no chart of yet: {site, name} or {}.
static func _chart_target(session: Object, slot: int, site_id: String, save: SiteDungeonSave) -> Dictionary:
	if session == null or not session.has_method(&"ensure_site_dungeon_roster"):
		return {}
	var roster: Dictionary = session.call(&"ensure_site_dungeon_roster")
	var plans: Dictionary = roster.get("plans_by_site_id", {})
	var ids := plans.keys()
	ids.sort()
	var free: Array = []
	for id: Variant in ids:
		if String(id) != site_id and String((plans[id] as Dictionary).get("preset", "")) == "" and not SiteLootBook.in_list(save, slot, "charted", String(id)):
			free.append(String(id))
	if free.is_empty():
		return {}
	var seed_v := int(session.get(&"world_seed"))
	var pick: String = free[RealmRng.draw_int_range(seed_v, SiteLootRoller.site_eid(site_id), RealmRng.STREAM_CNT_LOOT, 0x0D3, slot, 0, free.size() - 1)]
	var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(pick, {})
	return {site = pick, name = SiteDungeonStory.title_name(plans[pick], near)}


static func _journal(session: Object, slot: int, title: String, body: String) -> void:
	var surf: Object = session.get(&"surfaces") if session != null else null
	if surf != null and title != "" and surf.has_method(&"submit") and bool(surf.call(&"has_player", slot)):
		surf.call(&"submit", slot, &"add_journal", {"kind": JOURNAL_KIND, "title": title, "body": body})
		if surf.has_method(&"flush"):
			surf.call(&"flush")


# ------------------------------------------------------------------ keepsakes

## Settles `slot`'s open keepsake promises: one no longer in the pack was sold or lost (the owner hears: a Betray deed
## against them, a journal line); one kept past keep_days is kept (the owner stops asking: a lesser Betray deed, and
## the thing is the player's now). Returns [{id, state}] of what changed.
static func settle(session: Object, slot: int) -> Array:
	var save := SiteDungeonSave.of(session)
	var led := ledger_of(session, slot)
	var cat := SiteLootCatalog.get_default()
	var out: Array = []
	if save == null or led == null:
		return out
	var pr := SiteLootBook.promises(save, slot)
	var keep_days := int((cat.rules.get("keepsake", {}) as Dictionary).get("keep_days", 12))
	var today := _day(session)
	var ks := pr.keys()
	ks.sort()
	for kid: Variant in ks:
		var p: Dictionary = pr[kid]
		if String(p.get("state", "")) != "open":
			continue
		var iid := int(RealmRng.from_hex64(String(p.get("item", ""))).get("value", 0))
		var it := led.get_item(slot, iid)
		var krow := cat.row("keepsakes", String(kid))
		var state := ""
		if it == null:
			state = "sold"
		elif today - int(p.get("day", 0)) >= keep_days:
			state = "kept"
			it.owner_of_record = it.holder_id
		if state == "":
			continue
		p["state"] = state
		p["day"] = today
		_deed(session, slot, &"Betray", String(p.get("owner", "")), "keepsake_" + state, 1.0 if state == "sold" else 0.5)
		_journal(session, slot, _fill(cat.text("keepsake_%s_title" % state), {"item": String(krow.get("name", kid))}), String(krow.get(state + "_line", "")))
		out.append({id = String(kid), state = state})
	return out


static func _deed(session: Object, slot: int, kind: StringName, owner_key: String, subkind: String, magnitude: float) -> Dictionary:
	var deeds: Object = session.get(&"deeds") if session != null else null
	if deeds == null or owner_key == "":
		return {}
	return deeds.call(&"record", slot, kind, {"victim_key": owner_key, "subkind": subkind, "magnitude": magnitude})


## The open promise whose owner is Person `npc` and whose keepsake is in the pack: {id, row, item_id} or {}.
static func promise_for(session: Object, slot: int, npc: int) -> Dictionary:
	var save := SiteDungeonSave.of(session)
	var led := ledger_of(session, slot)
	var deeds: Object = session.get(&"deeds") if session != null else null
	if save == null or led == null or deeds == null or npc == 0:
		return {}
	var pr := SiteLootBook.promises(save, slot)
	var ks := pr.keys()
	ks.sort()
	for kid: Variant in ks:
		var p: Dictionary = pr[kid]
		if String(p.get("state", "")) != "open" or int(deeds.call(&"person_by_key", String(p.get("owner", "")))) != npc:
			continue
		var iid := int(RealmRng.from_hex64(String(p.get("item", ""))).get("value", 0))
		if led.get_item(slot, iid) != null:
			return {id = String(kid), promise = p, item_id = iid}
	return {}


## ValleyTalk._decorate hook: the owner of a keepsake in the pack asks for it, and the menu offers it back.
static func talk_decorate(talk: Object, out: Dictionary, npc: int) -> Dictionary:
	if talk == null or bool(out.get("closed", false)) or npc == 0:
		return out
	var session: Object = talk.call(&"_session")
	var slot := int(talk.get(&"player_slot"))
	settle(session, slot)
	var pf := promise_for(session, slot, npc)
	if pf.is_empty():
		return out
	var cat := SiteLootCatalog.get_default()
	var krow := cat.row("keepsakes", String(pf.id))
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	for row: Dictionary in menu:
		if String(row.get("id", "")).begins_with(MENU_PREFIX):
			return out
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	menu.insert(at, {"id": MENU_PREFIX + String(pf.id), "label": _fill(cat.text("keepsake_menu"), {"item": String(krow.get("name", pf.id))})})
	out["menu"] = menu
	var lines: Array = (out.get("lines", []) as Array).duplicate()
	var asked_key := "db_keepsake_asked_" + String(pf.id)
	if not talk.has_meta(asked_key):
		talk.set_meta(asked_key, true)
		lines.append({"who": npc, "text": String(krow.get("ask", "")), "kind": "keepsake"})
		out["lines"] = lines
	return out


## ValleyTalk._scene_choice hook for "keepsake:<id>": the keepsake goes home over the ledger (return_keepsake), the
## owner's thanks land in the one purse, a Gift deed (standing with them and the town), a journal line; saved.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	if talk == null or not choice.begins_with(MENU_PREFIX):
		return {}
	var session: Object = talk.call(&"_session")
	var slot := int(talk.get(&"player_slot"))
	var npc := int(talk.get(&"talking"))
	var kid := choice.trim_prefix(MENU_PREFIX)
	var res := give_back(session, slot, npc, kid)
	var lines: Array = []
	if bool(res.get("ok", false)):
		lines.append({"who": npc, "text": String(res.line), "kind": "keepsake"})
	var svc: Object = talk.call(&"_service")
	var pid := int(talk.call(&"_player_person"))
	var menu: Array = []
	if svc != null:
		var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		menu = svc.call(&"_menu", pid, npc, c, sess)
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": lines, "menu": menu, "closed": false,
		"outcome": "keepsake_returned" if bool(res.get("ok", false)) else "", "keepsake": res}


## Gives keepsake `kid` back to Person `npc` for `slot` (the talk choice's work; tests call it through talk_choice).
static func give_back(session: Object, slot: int, npc: int, kid: String) -> Dictionary:
	var pf := promise_for(session, slot, npc)
	if pf.is_empty() or String(pf.id) != kid:
		return {"ok": false, "error": "no such keepsake for them"}
	var cat := SiteLootCatalog.get_default()
	var krow := cat.row("keepsakes", kid)
	var led := ledger_of(session, slot)
	var r := led.submit_command(slot, "return_keepsake", {"item_id": int(pf.item_id), "reward_cp": int(krow.get("reward_cp", 0))})
	if not bool(r.get("ok", false)):
		return r
	var purse: Object = session.get(&"purse")   # theme-lint: ok (ValleySession member name: the one purse)
	if purse != null:
		purse.call(&"reconcile", slot)
	var p: Dictionary = pf.promise
	p["state"] = "returned"
	p["day"] = _day(session)
	var deed := _deed(session, slot, &"Gift", String(p.get("owner", "")), "keepsake_returned", 1.5)
	_journal(session, slot, _fill(cat.text("keepsake_returned_title"), {"item": String(krow.get("name", kid))}), String(krow.get("return_line", "")))
	return {"ok": true, "cp": int(r.get("cp", 0)), "line": String(krow.get("return_line", "")), "deed_ok": bool(deed.get("ok", false))}


# ------------------------------------------------------------------ tools that open new play

## ValleySiteDungeons.use_point hook: a refused point step answered by a tool in the pack. The key ring opens one key
## lock a site without its key; the grapnel opens a one-way door from the barred side. Returns `ps` or the new steps
## {ok, why, steps, text}.
static func tool_steps(session: Object, plan: Dictionary, built: Dictionary, player_slot: int, point_id: String, ps: Dictionary) -> Dictionary:
	if bool(ps.get("ok", false)) or session == null:
		return ps
	var why := String(ps.get("why", ""))
	var site_id := String(plan.get("site_id", ""))
	var id := point_id.split(":", true, 1)[1] if point_id.contains(":") else ""
	var cat := SiteLootCatalog.get_default()
	var save := SiteDungeonSave.of(session)
	if save == null or id == "":
		return ps
	if why == "no_key" and holds_tool(session, player_slot, "key_ring"):
		if SiteLootBook.in_list(save, player_slot, "rings", site_id):   # one lock a site (loot_rules key_ring_uses_per_site)
			var out := ps.duplicate()
			out["text"] = cat.text("key_ring_spent") if _relic_line(session, player_slot, "key_ring") == "" else cat.text("relic_spent")
			return out
		SiteLootBook.add_to_list(save, player_slot, "rings", site_id)
		return {ok = true, why = "", steps = [["open_lock", id]], text = _or(_relic_line(session, player_slot, "key_ring"), cat.text("key_ring")), tool = "key_ring"}
	if why == "barred_from_this_side" and holds_tool(session, player_slot, "grapnel"):
		var steps: Array = [["open_oneway", id]]
		if String(((plan.get("mission", {}) as Dictionary).get("shortcut", {}) as Dictionary).get("edge", "")) == id:
			steps.append(["open_shortcut", ""])
		return {ok = true, why = "", steps = steps, text = _or(_relic_line(session, player_slot, "grapnel"), cat.text("grapnel")), tool = "grapnel"}
	return ps


## LivingValley._site_level_visited hook: with the lantern in the pack, the level's unfound hidden ways are told.
## Returns the line ("" when none).
static func lantern_line(session: Object, player_slot: int, plan: Dictionary, level: int) -> String:
	if not holds_tool(session, player_slot, "lantern"):
		return ""
	var save := SiteDungeonSave.of(session)
	var site_id := String(plan.get("site_id", ""))
	var cat := SiteLootCatalog.get_default()
	var found: Array = save.slot_state(player_slot, site_id).get("secrets_found", []) if save != null else []
	var tells: Dictionary = cat.section("text").get("lantern_tells", {})
	for s_v: Variant in (plan.get("mission", {}) as Dictionary).get("secrets", []):
		var s: Dictionary = s_v
		if int(s.get("level", -1)) == level and not found.has(String(s.get("id", ""))):
			return _fill(_or(_relic_line(session, player_slot, "lantern"), cat.text("lantern")), {"tell": String(tells.get(String(s.get("tell", "")), String(s.get("tell", ""))))})
	return ""


const HOARD_AFTER_S := 3.0          # the fall and its words first, then what he kept (the HUD holds three lines at once)


## ValleySiteDungeons._on_site_hit hook: the boss's hoard went into the pack with his fall; the player is told what it was,
## a moment after the fall itself. `sent`: the slay command's answer. True when there was something to tell.
static func on_hoard(lv: Node, slot: int, sent: Dictionary) -> bool:
	var res: Dictionary = sent.get("result", sent) if sent.get("result", sent) is Dictionary else {}
	var loot: Dictionary = res.get("loot", {}) if res.get("loot", {}) is Dictionary else {}
	if loot.is_empty() or lv == null or lv.get(&"hud") == null or slot != int(lv.get(&"local_slot")):
		return false
	var tell := func() -> void:
		if is_instance_valid(lv):
			on_reward(lv, slot, {results = [{result = {loot = loot}}]})
	if lv.is_inside_tree():
		lv.get_tree().create_timer(HOARD_AFTER_S).timeout.connect(tell)
	else:
		tell.call()
	return true


## Scene hook after a reward point is used: the find said in a toast; a chart's site goes on the map. True when the
## DB loot answered (the old chest then stays shut: no showers).
static func on_reward(lv: Node, slot: int, res: Dictionary) -> bool:
	var loot := {}
	for r_v: Variant in res.get("results", []):
		if r_v is Dictionary:
			var inner: Dictionary = (r_v as Dictionary).get("result", r_v) if (r_v as Dictionary).get("result") is Dictionary else r_v
			if inner.get("loot") is Dictionary:
				loot = inner["loot"]
	if loot.is_empty():
		return false
	var hud: Variant = lv.get(&"hud")
	var line := " ".join(PackedStringArray(loot.get("lines", [])))
	if hud != null and is_instance_valid(hud) and line != "":
		(hud as Object).call(&"show_toast", line)
	lv.set_meta(&"db_loot_last", loot)
	for f: Dictionary in loot.get("finds", []):
		if String(f.get("cls", "")) == "chart":
			reveal_chart(lv, String(f.get("chart_site", "")))
	return true


## Puts site `site_id`'s mouth on the map of the scene's player (MapKnowledge: a known place, the fog round it lifted).
static func reveal_chart(lv: Node, site_id: String) -> bool:
	var session: Object = lv.get(&"session")
	var world: Object = lv.get(&"world")
	if session == null or world == null or site_id == "":
		return false
	var roster: Dictionary = session.call(&"ensure_site_dungeon_roster")
	var ds := int((roster.get("slots_by_site_id", {}) as Dictionary).get(site_id, -1))
	var region: Object = world.get(&"region")
	var design: Object = region.get(&"design") if region != null else null
	if ds < 0 or design == null:
		return false
	for e: Variant in design.get(&"entrances"):
		if e is Dictionary and int((e as Dictionary).get("slot", -2)) == ds and (e as Dictionary).get("mouth") is Vector2:
			var mth: Vector2 = (e as Dictionary)["mouth"]
			var mk := MapKnowledge.of(session)
			var ls := int(lv.get(&"local_slot"))
			var plan: Dictionary = (roster.get("plans_by_site_id", {}) as Dictionary).get(site_id, {})
			var near: Dictionary = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
			mk.mark(ls, {"id": "chart:" + site_id, "kind": "place", "pos": [mth.x, mth.y], "words": SiteDungeonStory.title_name(plan, near),
				"source": "chart", "truth": "true", "state": "known", "tick": _day(session) * TICKS_PER_DAY})
			mk.reveal(ls, Vector3(mth.x, 0.0, mth.y), 30.0)
			return true
	return false


# ------------------------------------------------------------------ sets

## PlayerGear.turned hook: the share more of a blow of `type` a set worn together turns (per piece past the first,
## capped by loot_rules set_ward).
static func ward(led: ItemLedger, slot: int, type: String) -> float:
	if led == null or not led.is_slot_active(slot):
		return 0.0
	var eq: Dictionary = led.slot_state(slot).get("equipment", {})
	var by_set := {}
	var wards := {}
	for k: Variant in eq.keys():
		var m := SiteLootGrant.meta(led.get_item(slot, int(eq[k])))
		if String(m.get("cls", "")) != "set":
			continue
		var sid := String(m.get("set", ""))
		var pieces: Dictionary = by_set.get(sid, {})
		pieces[String(m.get("id", ""))] = true
		by_set[sid] = pieces
		wards[sid] = String(m.get("ward", "all"))
	if by_set.is_empty():
		return 0.0
	var sw: Dictionary = SiteLootCatalog.get_default().rules.get("set_ward", {})
	var tot := 0.0
	for sid: Variant in by_set.keys():
		var n := (by_set[sid] as Dictionary).size()
		var w := String(wards[sid])
		if n >= 2 and (w == "all" or w == type):
			tot += float(sw.get("per_piece", 0.04)) * float(n - 1)
	return minf(tot, float(sw.get("max", 0.1)))
