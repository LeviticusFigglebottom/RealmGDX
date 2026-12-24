class_name SiteLootRoller
extends RefCounted
## Cloud DB part 3 (docs/cloud/db/LOOT.md): what a whole site dungeon holds, drawn once from its plan and the world
## seed: the manifest. Every reward room's slice (coin, the dwellers' goods, at most room_things meant things) and the
## boss hoard (keyed by kind), within the caps of data/dungeons/db/loot_rules.json: per room, per site (by tier) and
## the ceilings no hoard passes, the dragon's included. Pure data; RealmRng (STREAM_CNT_LOOT) only; the same plan and
## seed always give the same manifest. What a manifest names is resolved against the world when a room is opened
## (SiteLoot: a unique found elsewhere is gone, a tool the player holds is not given twice).
##
## Planted faults (tests/test_db_loot_roller.gd): fault "no_caps" lifts every cap, so the cap checks must go red.

const STREAM := RealmRng.STREAM_CNT_LOOT
const K_ROOM := 0x0D1
const K_BOSS := 0x0D2
const PRICED_TRIES := 8          # draws a room with a price may take until one of them is a thing

static var fault := ""


static func site_eid(site_id: String) -> int:
	return RealmRng.hash_string("dbloot:" + site_id) & 0x7FFFFFFFFFFF


## {site_id, kind, tier, faction, dwellers, builders, rooms: {room_id: slice}, room_order: [room ids], boss: slice
## or {}, boss_room, totals: {cp, things, uniques}}. A slice: {room, reward, tier, secret, boss, cp, goods: [{id,
## count}], finds: [{cls, id, alts: [ids tried in order when the first is gone]}], line}.
static func manifest(plan: Dictionary, world_seed: int, cat: SiteLootCatalog) -> Dictionary:
	var site_id := String(plan.get("site_id", ""))
	var kind := String(plan.get("kind", ""))
	var tier := clampi(int(plan.get("tier", 1)), 1, 6)
	var faction := String(plan.get("faction", ""))
	var occ := cat.occupants(kind, faction)
	var bld := cat.builders(kind)
	var eid := site_eid(site_id)
	var out := {site_id = site_id, kind = kind, tier = tier, faction = faction, dwellers = occ, builders = bld,
		rooms = {}, room_order = [], boss = {}, boss_room = "", totals = {cp = 0, things = 0, uniques = 0}}
	var nocap := fault == "no_caps"
	var things_left := 999 if nocap else int(cat.cap_at("site_things", tier))
	var uniq_left := 999 if nocap else cat.cap("site_uniques", 1)
	var cp_left := 1 << 40 if nocap else int(cat.cap_at("site_cp", tier))
	var room_things := 99 if nocap else cat.cap("room_things", 2)
	var used := {}
	var rewards: Array = SitePosts.rewards(plan)         # cloud DB: with those that ask a price (POSTS.md)
	var owed: int = rewards.filter(func(x: Variant) -> bool: return x is Dictionary and bool((x as Dictionary).get("priced", false))).size()
	var ri := 0
	for rw_v: Variant in rewards:
		if not (rw_v is Dictionary):
			continue
		var rw: Dictionary = rw_v
		var room := String(rw.get("room", ""))
		if room == "" or (out.rooms as Dictionary).has(room):
			continue
		if bool(rw.get("boss", false)):
			out.boss_room = room
			continue
		ri += 1
		var sl := _room_slice(cat, rw, tier, kind, occ, bld, eid, world_seed, ri, nocap)
		sl.cp = mini(int(sl.cp), cp_left)
		cp_left -= int(sl.cp)
		# the meant things
		var rk: Dictionary = (cat.rules.get("rooms", {}) as Dictionary).get(String(rw.get("kind", "hoard")), (cat.rules.get("rooms", {}) as Dictionary).get("hoard", {}))
		var draws := int(rk.get("draws", 1)) + (int(cat.rules.get("secret_draws", 0)) if bool(rw.get("secret", false)) else 0)
		if nocap:
			draws += 6
		if bool(rw.get("priced", false)):
			owed -= 1                              # (the others leave it its one)
		var got := 0
		var things: Dictionary = rk.get("things", {})
		if bool(rw.get("priced", false)):          # what asks a price is worth it: one meant thing for certain
			things = things.duplicate()
			things.erase("none")
			draws = maxi(draws, PRICED_TRIES)
		for d in draws:
			if got >= room_things or things_left <= owed or (got > 0 and bool(rw.get("priced", false)) and d >= int(rk.get("draws", 1))):
				break
			var cls := _pick_w(things, world_seed, eid, K_ROOM + ri * 16 + d, 0)
			if cls == "" or cls == "none":
				continue
			if cls == "unique" and uniq_left <= 0:
				continue
			var cands := cat.candidates(cls, kind, tier, occ, bld)
			var f := _choose(cands, used, world_seed, eid, K_ROOM + ri * 16 + d)
			if f.is_empty():
				continue
			f["cls"] = cls
			(sl.finds as Array).append(f)
			used[String(f.id)] = true
			got += 1
			things_left -= 1
			if cls == "unique":
				uniq_left -= 1
		if got == 0 and bool(rw.get("priced", false)) and things_left > 0:      # every draw came to a thing already dealt
			for cls: String in ["set", "relic", "lore", "tool", "unique", "chart"]:
				var f := _choose(cat.candidates(cls, kind, tier, occ, bld), used, world_seed, eid, K_ROOM + ri * 16 + 8)
				if not f.is_empty():
					f["cls"] = cls
					(sl.finds as Array).append(f)
					used[String(f.id)] = true
					things_left -= 1
					break
		(out.rooms as Dictionary)[room] = sl
		(out.room_order as Array).append(room)
	_keepsake_floor(out, cat, kind, tier, occ, bld, eid, world_seed, used, things_left, room_things)
	if String(out.boss_room) != "" or bool(plan.get("has_boss", false)):
		out.boss = _boss_slice(cat, kind, tier, occ, eid, world_seed, used, nocap, cat.relic_of(String(plan.get("preset", ""))))
		(out.boss as Dictionary)["room"] = String(out.boss_room)
	_history_find(out, 999 if nocap else int(cat.cap_at("site_things", tier)), room_things, 99 if nocap else cat.cap("ceiling_hoard_things" if bool((out.boss as Dictionary).get("grand", false)) else "boss_things"))
	_totals(out)
	return out


## The thing with a true line (SiteHistory), one a dungeon and within its caps: it takes the place of a relic of nobody
## in particular, else the free place farthest in, else the boss's, else that of the last thing drawn. Whose killing it
## tells of is read when it is found: the plan knows only that it lies there.
static func _history_find(out: Dictionary, site_things: int, room_things: int, boss_things: int) -> void:
	var slices: Array = []
	var things_left := site_things
	for i in range((out.room_order as Array).size() - 1, -1, -1):
		slices.append(out.rooms[out.room_order[i]])
		things_left -= ((slices.back() as Dictionary).finds as Array).size()
	if not (out.boss as Dictionary).is_empty():
		slices.append(out.boss)
	if slices.is_empty():
		return
	var f := {cls = "history", id = SiteHistory.PLAIN, alts = []}
	for sl: Dictionary in slices:
		for i in (sl.finds as Array).size():
			if String((sl.finds[i] as Dictionary).cls) == "relic":
				sl.finds[i] = f
				return
	for sl: Dictionary in slices:
		if (sl.finds as Array).size() < (boss_things if bool(sl.boss) else room_things) and (bool(sl.boss) or things_left > 0):
			(sl.finds as Array).append(f)
			return
	for sl: Dictionary in slices:
		for i in range((sl.finds as Array).size() - 1, -1, -1):
			if String((sl.finds[i] as Dictionary).cls) in ["set", "lore", "chart"]:
				sl.finds[i] = f
				return


## A keepsake somebody in town wants back is the one find that sends him home to a person: a site whose rooms drew none
## has one in its deepest room with space left, keepsake_floor_pct times in a hundred (within the site's things).
static func _keepsake_floor(out: Dictionary, cat: SiteLootCatalog, kind: String, tier: int, occ: String, bld: String,
		eid: int, seed_v: int, used: Dictionary, things_left: int, room_things: int) -> void:
	if things_left <= 0 or RealmRng.draw_int_range(seed_v, eid, STREAM, K_ROOM + 0xF00, 3, 0, 99) >= int(cat.rules.get("keepsake_floor_pct", 0)):
		return
	var order: Array = out.room_order
	for room: Variant in order:
		for f: Dictionary in (out.rooms[room] as Dictionary).finds:
			if String(f.cls) == "keepsake":
				return
	var f := _choose(cat.candidates("keepsake", kind, tier, occ, bld), used, seed_v, eid, K_ROOM + 0xF01)
	if f.is_empty():
		return
	f["cls"] = "keepsake"
	for i in range(order.size() - 1, -1, -1):
		var sl: Dictionary = out.rooms[order[i]]
		if (sl.finds as Array).size() < room_things:
			(sl.finds as Array).append(f)
			used[String(f.id)] = true
			return


static func _room_slice(cat: SiteLootCatalog, rw: Dictionary, tier: int, kind: String, occ: String, bld: String,
		eid: int, seed_v: int, ri: int, nocap: bool) -> Dictionary:
	var rk_id := String(rw.get("kind", "hoard"))
	var rooms: Dictionary = cat.rules.get("rooms", {})
	var rk: Dictionary = rooms.get(rk_id, rooms.get("hoard", {}))
	var band: Array = cat.cap_at("room_cp", tier) if cat.cap_at("room_cp", tier) is Array else [0, 0]
	var gdw := bld if rk_id == "cache" and bld != "" else occ
	var gr := cat.goods_row(gdw)
	var mult := maxf(float(cat.rules.get("dweller_cp_floor", 0.2)), float(gr.get("cp", 1.0))) * float(rk.get("cp", 1.0))
	var base := RealmRng.draw_int_range(seed_v, eid, STREAM, K_ROOM + ri * 16 + 9, 0, int(band[0]), int(band[1]))
	var cp := int(round(float(base) * mult))
	if not nocap:
		cp = mini(cp, int(float(band[1]) * float(cat.caps().get("room_cp_max_mult", 2.0))))
	var goods: Array = []
	var stacks := int(rk.get("goods", 0))
	if not nocap:
		stacks = mini(stacks, cat.cap("room_goods_stacks", 1))
	else:
		stacks += 4
	var pct := int(rk.get("goods_pct", 100))
	for s in stacks:
		if not nocap and pct < 100 and RealmRng.draw_int_range(seed_v, eid, STREAM, K_ROOM + ri * 16 + 14 + s, 3, 0, 99) >= pct:
			continue
		var g := _goods(gr, seed_v, eid, K_ROOM + ri * 16 + 10 + s, cat.cap("room_goods_count", 8), nocap)
		if not g.is_empty():
			goods.append(g)
	return {room = String(rw.get("room", "")), reward = rk_id, tier = int(rw.get("tier", 1)), secret = bool(rw.get("secret", false)),
		boss = false, cp = cp, goods = goods, finds = [], line = String(gr.get("line", "")), dwellers = gdw}


static func _boss_slice(cat: SiteLootCatalog, kind: String, tier: int, occ: String, eid: int, seed_v: int, used: Dictionary, nocap: bool, relic := "") -> Dictionary:
	var row := cat.boss_row(kind)
	var grand := bool(row.get("grand", false))
	var bm: Array = cat.rules.get("boss_tier_mult", [1.0])
	var mult := float(bm[clampi(tier, 1, bm.size()) - 1]) if not bm.is_empty() else 1.0
	var cpr: Array = row.get("cp", [0, 0])
	var cp := int(round(float(RealmRng.draw_int_range(seed_v, eid, STREAM, K_BOSS, 0, int(cpr[0]), int(cpr[1]))) * (1.0 if grand else mult)))
	var cp_cap := cat.cap("ceiling_hoard_cp") if grand else cat.cap("boss_cp_max")
	var th_cap := cat.cap("ceiling_hoard_things") if grand else cat.cap("boss_things")
	var un_cap := cat.cap("ceiling_hoard_uniques") if grand else cat.cap("boss_uniques")
	var gcap := cat.cap("ceiling_goods_count") if grand else cat.cap("room_goods_count")
	var st_cap := cat.cap("boss_goods_stacks", 2)
	if nocap:
		cp_cap = 1 << 40
		th_cap = 99
		un_cap = 99
		gcap = 999
		st_cap = 99
	cp = mini(cp, cp_cap)
	var gdw := String(row.get("dwellers", occ))
	var gr := cat.goods_row(gdw)
	var goods: Array = []
	for s in mini(int(row.get("goods", 1)) + (6 if nocap else 0), st_cap):
		var g := _goods(gr, seed_v, eid, K_BOSS + 1 + s, gcap, nocap, 2 if grand else 1)
		if not g.is_empty():
			goods.append(g)
	var finds: Array = []
	var want := mini(int(row.get("things", 1)) + (6 if nocap else 0), th_cap)
	# uniques first: the boss-only ones of the kind, then the kind's own; each find carries the rest as alternates
	var ulist := cat.boss_uniques(kind, tier)
	var free: Array = []
	for id: Variant in ulist:
		if not used.has(String(id)):
			free.append(String(id))
	if relic != "":                       # a dungeon laid out by hand: the one thing made for it, before any other
		free.push_front(relic)
	var nu := mini(un_cap, mini(want, free.size()))
	for i in nu:
		var alts: Array = free.slice(i + 1)
		finds.append({cls = "unique", id = String(free[i]), alts = alts})
		used[String(free[i])] = true
	# then a set piece, a book, a relic of who lived there (LOOT_TEN: no buyer takes a relic, so it comes last)
	var order := ["set", "lore", "relic"]
	var oi := 0
	while finds.size() < want and oi < order.size() * 2:
		var cls: String = order[oi % order.size()]
		var f := _choose(cat.candidates(cls, kind, tier, gdw, cat.builders(kind)), used, seed_v, eid, K_BOSS + 20 + oi)
		oi += 1
		if f.is_empty():
			continue
		f["cls"] = cls
		finds.append(f)
		used[String(f.id)] = true
	return {room = "", reward = "boss", tier = tier, secret = false, boss = true, grand = grand, cp = cp, goods = goods,
		finds = finds, line = String(row.get("line", "")), dwellers = gdw}


static func _goods(gr: Dictionary, seed_v: int, eid: int, key: int, cap_n: int, nocap: bool, scale := 1) -> Dictionary:
	var rows: Array = gr.get("goods", [])
	if rows.is_empty():
		return {}
	var w := {}
	for i in rows.size():
		w[str(i)] = int((rows[i] as Dictionary).get("weight", 1))
	var pick := _pick_w(w, seed_v, eid, key, 1)
	if pick == "":
		return {}
	var r: Dictionary = rows[int(pick)]
	var c: Array = r.get("count", [1, 1])
	var n := RealmRng.draw_int_range(seed_v, eid, STREAM, key, 2, int(c[0]), int(c[1])) * scale
	if nocap:
		n *= 12
	else:
		n = mini(n, cap_n)
	return {id = String(r.get("id", "")), count = n}


## One candidate not used yet in this site, drawn; {id, alts} (alts: the other free candidates, in id order).
static func _choose(cands: Array, used: Dictionary, seed_v: int, eid: int, key: int) -> Dictionary:
	var free: Array = []
	for c: Variant in cands:
		if not used.has(String(c)):
			free.append(String(c))
	if free.is_empty():
		return {}
	var i := RealmRng.draw_int_range(seed_v, eid, STREAM, key, 3, 0, free.size() - 1)
	var alts: Array = free.slice(i + 1)
	alts.append_array(free.slice(0, i))
	return {id = String(free[i]), alts = alts}


## A weighted pick of a {key: weight} Dictionary, keys in sorted order so the draw never depends on file order.
static func _pick_w(w_v: Variant, seed_v: int, eid: int, key: int, n: int) -> String:
	if not (w_v is Dictionary):
		return ""
	var w: Dictionary = w_v
	var keys := w.keys()
	keys.sort()
	var tot := 0
	for k: Variant in keys:
		tot += maxi(0, int(w[k]))
	if tot <= 0:
		return ""
	var r := RealmRng.draw_int_range(seed_v, eid, STREAM, key, n, 0, tot - 1)
	var acc := 0
	for k: Variant in keys:
		acc += maxi(0, int(w[k]))
		if r < acc:
			return String(k)
	return String(keys.back())


static func _totals(m: Dictionary) -> void:
	var cp := 0
	var th := 0
	var un := 0
	for room: Variant in (m.rooms as Dictionary).keys():
		var sl: Dictionary = m.rooms[room]
		cp += int(sl.cp)
		th += (sl.finds as Array).size()
		for f: Dictionary in sl.finds:
			un += 1 if String(f.cls) == "unique" else 0
	m.totals = {cp = cp, things = th, uniques = un, boss_cp = int((m.boss as Dictionary).get("cp", 0)),
		boss_things = ((m.boss as Dictionary).get("finds", []) as Array).size()}


## The slice for `room_id` (its boss hoard when it is the boss room), {} when the room gives nothing of the manifest.
static func slice_for(m: Dictionary, room_id: String) -> Dictionary:
	if room_id != "" and room_id == String(m.get("boss_room", "")):
		return m.get("boss", {})
	return (m.get("rooms", {}) as Dictionary).get(room_id, {})


## Cap violations of a manifest (empty when bounded). The checks the roller test runs over every kind and tier.
static func violations(m: Dictionary, cat: SiteLootCatalog) -> Array[String]:
	var e: Array[String] = []
	var tier := int(m.get("tier", 1))
	var band: Array = cat.cap_at("room_cp", tier)
	var room_cap := int(float(band[1]) * float(cat.caps().get("room_cp_max_mult", 2.0)))
	for room: Variant in (m.rooms as Dictionary).keys():
		var sl: Dictionary = m.rooms[room]
		if (sl.finds as Array).size() > cat.cap("room_things"):
			e.append("room %s: %d things" % [room, (sl.finds as Array).size()])
		if int(sl.cp) > room_cap:
			e.append("room %s: %d cp > %d" % [room, int(sl.cp), room_cap])   # voice-lint: ok (a check's own report, not for the player)
		if (sl.goods as Array).size() > cat.cap("room_goods_stacks"):
			e.append("room %s: %d goods stacks" % [room, (sl.goods as Array).size()])
		for g: Dictionary in sl.goods:
			if int(g.count) > cat.cap("room_goods_count"):
				e.append("room %s: %d %s" % [room, int(g.count), g.id])
	var t: Dictionary = m.totals
	if int(t.things) > int(cat.cap_at("site_things", tier)):
		e.append("site: %d things > %d" % [int(t.things), int(cat.cap_at("site_things", tier))])
	if int(t.uniques) > cat.cap("site_uniques"):
		e.append("site: %d uniques" % int(t.uniques))
	if int(t.cp) > int(cat.cap_at("site_cp", tier)):
		e.append("site: %d cp > %d" % [int(t.cp), int(cat.cap_at("site_cp", tier))])   # voice-lint: ok (a check's own report)
	var b: Dictionary = m.boss
	if not b.is_empty():
		var grand := bool(b.get("grand", false))
		if int(b.cp) > (cat.cap("ceiling_hoard_cp") if grand else cat.cap("boss_cp_max")):
			e.append("boss: %d cp" % int(b.cp))   # voice-lint: ok (a check's own report)
		if (b.finds as Array).size() > (cat.cap("ceiling_hoard_things") if grand else cat.cap("boss_things")):
			e.append("boss: %d things" % (b.finds as Array).size())
		var bu := 0
		for f: Dictionary in b.finds:
			bu += 1 if String(f.cls) == "unique" else 0
		if bu > (cat.cap("ceiling_hoard_uniques") if grand else cat.cap("boss_uniques")):
			e.append("boss: %d uniques" % bu)
		for g: Dictionary in b.goods:
			if int(g.count) > cat.cap("ceiling_goods_count"):
				e.append("boss: %d %s" % [int(g.count), g.id])
	if int(t.cp) + int(t.boss_cp) > cat.cap("ceiling_site_cp"):
		e.append("site and hoard: %d cp past the ceiling" % (int(t.cp) + int(t.boss_cp)))   # voice-lint: ok (a check's own report)
	return e
