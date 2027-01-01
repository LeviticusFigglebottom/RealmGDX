class_name DbBossRegion
extends RefCounted
## Cloud DB item 2: a boss that is an event for the whole region (the dragon: `region` in bosses.json). While it lives
## and nothing settled it, the town nearest its roost (the roster's `near` settlement) pays more for food and cloth
## (rules.region.price_k, a raid day a little more, never past price_k_max), and its people talk of it and of its
## raids, one day in raid_every_days; a bargain leaves tribute_k on those prices and the talk of tribute; slain, the
## prices come back and every town has the news (DbBossEnd.on_events, DbBossTalk). Bounded: at most towns_max towns
## a roost, one factor a town (the largest), a hard cap. No state of its own: it is read from the plan and the save.

## The multiplier on `good` in the market of `settlement_id` today (1.0 when no region boss bears on it).
static func price_k(session: Object, settlement_id: int, good: String, day: int) -> float:
	var R: Dictionary = DbBossBook.rules().get("region", {})
	return town_k(session, settlement_id, day) if (R.get("goods", []) as Array).has(good) else 1.0


## What a roost makes of the price of every good it bears on: the same for all of them.
static func town_k(session: Object, settlement_id: int, day: int) -> float:
	var R: Dictionary = DbBossBook.rules().get("region", {})
	var save := SiteDungeonSave.of(session) if session != null else null
	var k := 1.0
	var towns := 0
	for s: Dictionary in DbBossTalk.sites(session):
		var c: Dictionary = s.card
		if not bool(c.region) or SiteDungeonStory._near_id(s.near) != settlement_id:
			continue
		towns += 1
		if towns > int(R.get("towns_max", 3)):
			break
		k = maxf(k, roost_k(save, s, day, R))
	return minf(k, float(R.get("price_k_max", 1.15)))


## One roost's factor: living (raid days a little more), paid off (tribute), or nothing (slain, gone).
static func roost_k(save: SiteDungeonSave, s: Dictionary, day: int, R: Dictionary) -> float:
	var st := save.site_state(String(s.site_id)) if save != null else {}
	if int(st.get("boss_slain", 0)) != 0:
		return 1.0
	var tags: Array = st.get("boss_end", [])
	if not tags.is_empty():
		return float(R.get("tribute_k", 1.04)) if _bargained(s, tags) else 1.0
	return float(R.get("price_k", 1.12)) + (float(R.get("raid_bump_k", 0.02)) if raid_day(s, day, R) else 0.0)


static func _bargained(s: Dictionary, tags: Array) -> bool:
	for e: Variant in ((s.card as Dictionary).def as Dictionary).get("endings", []):
		if tags.has(String((e as Dictionary).get("id", ""))) and String((e as Dictionary).get("kind", "")) == "bargain":
			return true
	return false


## Is `day` a raid day of the roost of `s` (one day in raid_every_days, the roost's own)?
static func raid_day(s: Dictionary, day: int, R: Dictionary = {}) -> bool:
	var every := maxi(1, int((R if not R.is_empty() else DbBossBook.rules().get("region", {})).get("raid_every_days", 7)))
	return posmod(day, every) == posmod(String(s.site_id).hash(), every)


## What the town near the roost says today: its raid on a raid day, its tribute, or its talk; "" once it is slain.
static func talk(session: Object, s: Dictionary, day: int, pick: int) -> String:
	var save := SiteDungeonSave.of(session) if session != null else null
	var c: Dictionary = s.card
	var st := save.site_state(String(s.site_id)) if save != null else {}
	if int(st.get("boss_slain", 0)) != 0:
		return ""                                # (what the town says of its fall is his own line: DbBossTalk.fallen)
	var tags: Array = st.get("boss_end", [])
	if not tags.is_empty():
		return DbBossBook.line(c, "region_tribute") if _bargained(s, tags) else ""
	if raid_day(s, day):
		return DbBossBook.line(c, "region_raid")
	var pool: Array = (DbBossBook.text().get("generic", {}) as Dictionary).get("region_talk", [])
	return DbBossBook.line(c, "region_talk/%d" % (pick % pool.size())) if not pool.is_empty() else ""


## After each Chronicle price sync of the walked town (ValleySession._sync_market_prices_from_chronicle, one line):
## its region boss's factor on the board. Returns the factor used on food (1.0: none).
static func apply_market(session: Object, settlement_id: int) -> float:
	var sf: Variant = session.get(&"surfaces") if session != null else null
	if sf == null:
		return 1.0
	var mk: Variant = (sf as Object).get(&"market")
	if not (mk is Dictionary) or not ((mk as Dictionary).get("price_mult_bp") is Dictionary):
		return 1.0
	var mult: Dictionary = (mk as Dictionary).price_mult_bp
	var day := DbBossEnd.today(session)
	var used := 1.0
	var goods: Array = DbBossBook.rules().get("region", {}).get("goods", [])
	var here := town_k(session, settlement_id, day)      # once for the market: it reads the card of every dungeon of the realm
	for g: Variant in mult.keys():
		var k := here if goods.has(String(g)) else 1.0
		if k == 1.0:
			continue
		used = maxf(used, k)
		mult[g] = clampi(roundi(float(int(mult[g])) * k), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	return used
