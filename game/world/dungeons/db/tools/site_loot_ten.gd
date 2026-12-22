class_name SiteLootTen
extends RefCounted
## Cloud DB play, item 4 (docs/cloud/db/LOOT_TEN.md): a hero clears ten site dungeons in a row through the live loot
## path (SiteLoot.after_progress: the manifest of SiteLootRoller, granted by the ItemLedger command add_site_find), with
## the gear a New Journey gives (StartGear.plan_creator of a discipline), and the run is judged by the gear's own
## numbers against his kit, the smith's and the towns' prices. Headless: a stand-in session holds a real ItemLedger and a
## real SiteDungeonSave, as test_db_loot_roller does; the plans are real (SiteDungeonPlanner.plan).
##
## What each find is to him:
##   used    gear he takes up at once: a weapon with more damage a minute than his best of its family (melee or ranged),
##           a shield that turns more, or a piece that raises his protection (PlayerGear.turned over head, torso, arms
##           and legs against cut, pierce and crush, set ward included) or fills an empty place on his body
##   play    a thing that opens play: a tool, a chart, a keepsake to give back, a book that teaches a boss
##   read    a book with no boss in it (the journal keeps the text)
##   trophy  a relic or a curio unique: worn at the neck, no buyer in town takes it (ItemTrade refuses curios)
##   sold    gear worse than his kit that the smith or the market pays SELL_MIN cp or more for
##   thrown  gear worse than his kit that sells for less than SELL_MIN cp
## Against the smith: every gear find's power beside the best the city smith's rack makes of the same base (GearMaker at
## "rich", the shop's wealth in a city, SMITH_SAMPLES pieces) and beside the best the player can forge at the smithy's
## station (StationCraft's arming blade, steeled iron, brine and blue temper, skill at its cap).
## RealmRng only (through the roller and GearMaker); nothing here touches a live system.

const SELL_MIN := 20
const SMITH_SAMPLES := 24
const ZONES: Array[String] = ["head", "torso", "arms", "legs"]
const TYPES: Array[String] = ["cut", "pierce", "crush"]
const BETTER := 1.03               ## a weapon or shield must be this much better than his own to be taken up
const BETTER_ARMOUR := 0.005       ## protection a piece must add (share of a blow) to be worn

## The runs: a kind mix in a size (tier range); the hero's discipline. `kinds` are walked round in order.
const RUNS := [
	{"id": "tombs_small", "kinds": ["barrow", "catacomb", "crypt", "haunted_manor"], "tiers": [1, 2], "disc": "blade"},
	{"id": "tombs_large", "kinds": ["barrow", "catacomb", "crypt", "haunted_manor"], "tiers": [3, 5], "disc": "staff"},
	{"id": "beasts_small", "kinds": ["cave", "lair", "beast_nest", "insect_hive", "warren", "ice_cavern"], "tiers": [1, 2], "disc": "bow"},
	{"id": "beasts_large", "kinds": ["cave", "lair", "beast_nest", "insect_hive", "warren", "ice_cavern"], "tiers": [3, 5], "disc": "blade"},
	{"id": "delvers_small", "kinds": ["mine", "delve_hold", "siege_tunnel", "lava_depth"], "tiers": [1, 2], "disc": "hybrid"},
	{"id": "delvers_large", "kinds": ["mine", "delve_hold", "siege_tunnel", "lava_depth"], "tiers": [3, 5], "disc": "bow"},
	{"id": "water_small", "kinds": ["sunken_temple", "flooded_depth", "cult_shrine", "smugglers_cove", "sewer"], "tiers": [1, 2], "disc": "staff"},
	{"id": "water_large", "kinds": ["sunken_temple", "flooded_depth", "cult_shrine", "smugglers_cove", "sewer"], "tiers": [3, 5], "disc": "hybrid"},
	{"id": "vaults_small", "kinds": ["spire", "vault_library", "oubliette", "ruin_hideout", "fey_hollow"], "tiers": [1, 2], "disc": "bow"},
	{"id": "vaults_large", "kinds": ["spire", "vault_library", "oubliette", "ruin_hideout", "fey_hollow"], "tiers": [3, 5], "disc": "blade"},
	{"id": "long_road", "kinds": ["barrow", "cave", "mine", "sewer", "spire", "lair", "sunken_temple", "warren", "delve_hold", "oubliette"], "tiers": [1, 6], "disc": "hybrid"},
	{"id": "dragon", "kinds": ["cave", "barrow", "mine", "ruin_hideout", "lair", "spire", "lava_depth", "ice_cavern", "delve_hold", "dragon_roost"], "tiers": [2, 5], "disc": "blade", "grand": true},
]

static var fault := ""             ## planted faults for the tests: "coin_x10" (every coin and good of a find x10)


class FakeGS:
	extends RefCounted
	var subs := {}
	func register_subsystem(n: String, s: Object) -> void:
		subs[n] = s
	func get_subsystem(n: String) -> Object:
		return subs.get(n, null)


class FakeM9:
	extends RefCounted
	var item_ledger: ItemLedger = null


class FakeStore:
	extends RefCounted
	func display_name(id: int) -> String:
		return "Person %d" % id


class FakeDeeds:
	extends RefCounted
	var store := FakeStore.new()
	func ensure() -> Object:
		return store
	func person_by_key(k: String) -> int:
		return 500 + (RealmRng.hash_string(k) & 0xFF)
	func record(_slot: int, _kind: StringName, _opts: Dictionary) -> Dictionary:
		return {"ok": true}


class FakeSession:
	extends RefCounted
	var game_session := FakeGS.new()
	var m9_world := FakeM9.new()
	var world_seed := 7
	var purse: Object = null
	var deeds := FakeDeeds.new()
	var surfaces: Object = null
	var deed_history: Array = []
	var roster := {}
	var tick := 0
	func ensure_site_dungeon_roster(_rp: Dictionary = {}) -> Dictionary:
		return roster
	func _current_chronicle_tick() -> int:
		return tick


# ------------------------------------------------------------------ the hero

## A New Journey hero of `disc` in a fresh ledger: {session, led, gear, coin0}.
static func hero(disc: String, world_seed: int) -> Dictionary:
	var sess := FakeSession.new()
	sess.world_seed = world_seed
	var led := ItemLedger.new(null, world_seed, 105, 1440 * 3)
	sess.m9_world.item_ledger = led
	led.join_player(0, 1000, "Hero")
	var c := CreatorRules.default_creator()
	c["discipline"] = disc
	c = CreatorRules.finalize(c)
	var ctx := {"seed": world_seed, "person": 1000, "biome": "temperate_meadow", "place": "Belorgard", "wealth": "middling",
		"salt": 0, "culture": "hearthfolk", "year": 105, "tick": 0}
	StartGear.grant_into(led, 0, StartGear.plan_creator(c), ctx)
	var coin0 := int((c.get("derived", {}) as Dictionary).get("coin_cp", 0))
	SiteDungeonSave.register(sess)
	return {"session": sess, "led": led, "gear": PlayerGear.new(led, 0), "coin0": coin0}


## The real plan of a site: kind, tier, the world seed and its place in the run.
static func plan_of(kind: String, tier: int, world_seed: int, i: int) -> Dictionary:
	var sid := "ten_%s_%d_%d_%d" % [kind, tier, world_seed, i]
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = RealmRng.hash_string(sid) & 0x7FFFFFFF, kind = kind, tier = tier, biome = "mixed_forest"})
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())


static func tier_at(run: Dictionary, i: int) -> int:
	var t: Array = run.tiers
	return int(t[0]) + int(round(float(int(t[1]) - int(t[0])) * float(i) / 9.0))


# ------------------------------------------------------------------ the gear's numbers

## Damage a minute of a weapon (GearCatalog.stat_rows: its moveset damage times blows a minute).
static func dpm(it: ItemModel) -> float:
	var dmg := 0.0
	var speed := 0.0
	for r: Dictionary in GearCatalog.stat_rows(it):
		if String(r.key) == "damage":
			dmg = float(r.value)
		elif String(r.key) == "speed":
			speed = float(r.value)
	return dmg * speed


static func family(it: ItemModel) -> String:
	return String(GearCatalog.moveset(it).get("family", "melee")) if GearCatalog.kind(it) == &"weapon" else ""


## The hero's protection: the mean share of a blow his armour turns over the body's four zones and three kinds of blow.
static func protection(led: ItemLedger, gear: PlayerGear) -> float:
	var t := 0.0
	for z: String in ZONES:
		for ty: String in TYPES:
			t += gear.turned(z, ty)
	return t / float(ZONES.size() * TYPES.size())


## A piece's own power, to set beside the smith's of the same base: a weapon's damage a minute, a shield's share
## turned, a piece of armour's mean reduce (0 for what has none).
static func power(it: ItemModel) -> float:
	match GearCatalog.kind(it):
		&"weapon":
			return dpm(it)
		&"shield":
			return float(WeaponLoadoutController.get_shield_entry(it.base_id).get("block_eff", 0.8)) * GearCatalog.quality_mult(it)
		&"armour":
			var r := GearCatalog.reduce_of(it)
			return (float(r.get("cut", 0.0)) + float(r.get("pierce", 0.0)) + float(r.get("crush", 0.0))) / 3.0 if not r.is_empty() else 0.0
	return 0.0


static var _smith := {}


## The best a city smith's rack makes of `base` (SMITH_SAMPLES pieces at the rich wealth the city's shop makes at).
static func smith_best(data: CraftingData, base: String, focus := false) -> Dictionary:
	var key := base + ("|focus" if focus else "")
	if _smith.has(key):
		return _smith[key]
	var best := {"power": 0.0, "price": 0, "name": ""}
	for p in SMITH_SAMPLES:
		var it := GearMaker.make(data, base, {"seed": 4242 + p, "person": 77 + p * 131, "biome": "temperate_meadow", "wealth": "rich", "salt": p, "culture": "hearthfolk", "place": "the city"}, {"focus": focus})
		if it == null:
			continue
		var pw := power(it)
		if pw > float(best.power):
			best = {"power": pw, "price": GearCatalog.price_cp(it), "name": it.display_name}
	_smith[key] = best
	return best


## The best piece a player forges at the smithy's station (StationCraft: the arming blade, steeled, brine and blue temper,
## the station's skill at its cap): {power, base, quality}.
static func station_best(led: ItemLedger) -> Dictionary:
	var r := led.submit_command(0, "forge_item", {"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bloom", "share": 0.875}, {"material": "add.carbon", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.brine", "temper": "t.blue", "folds": 0,
			"skill": float(StationCraft.SKILL_MAX), "tool_q": 0.5, "station": "st.forge"},
		"station_present": true})
	var it: ItemModel = led.get_item(0, int(r.get("item_id", 0))) if bool(r.get("ok", false)) else null
	if it == null:
		return {"power": 0.0, "base": "wpn.blade.arming", "band": "", "error": str(r.get("error", ""))}
	var out := {"power": power(it), "base": it.base_id, "band": GearCatalog.band(it), "price": GearCatalog.price_cp(it)}
	led.remove_item(0, it.item_id)
	return out


## The best smith-made weapon of the city rack (any base it may stand there): {power, base}.
static func rack_best(data: CraftingData) -> Dictionary:
	var k: Dictionary = (ItemSources.doc()["keepers"] as Dictionary)["smith"]
	var best := {"power": 0.0, "base": ""}
	for id: String in (k["weapons"] as Dictionary):
		var b := smith_best(data, id)
		if float(b.power) > float(best.power):
			best = {"power": float(b.power), "base": id}
	return best


# ------------------------------------------------------------------ the town's prices

## What things cost in town: a horse (Harrow's Stable), the three deeds (ManorEstateSim), good armour (the smith's ask
## for a hauberk and an open helm at a town's ordinary price), the smithy's day of work (two shifts, TradeSkills' best).
static func prices(data: CraftingData) -> Dictionary:
	var horse := 0
	var m: Variant = DataRoot.load_json("ai/mounts.json")
	for h_v: Variant in ((m as Dictionary).get("horses", []) if m is Dictionary else []):
		if h_v is Dictionary and String((h_v as Dictionary).get("species", "")) == "horse":
			horse = int((h_v as Dictionary).get("price_cp", 0)) if horse == 0 else mini(horse, int((h_v as Dictionary).get("price_cp", 0)))
	var tiers: Dictionary = ManorEstateSim.ESTATE_TIERS
	var armour := 0
	for b: String in ["arm.hauberk", "arm.open_helm"]:
		var it := GearMaker.make(data, b, {"seed": 1, "person": 5, "wealth": "middling", "biome": "temperate_meadow"})
		armour += ceili(float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_ASKS) if it != null else 0
	var wage := int((ValleySurfaces.WORKPLACES[&"smithy"] as Dictionary).wage)
	return {"horse": horse, "cottage": int((tiers["rustic_cottage"] as Dictionary).deed_price_cp),
		"town_house": int((tiers["town_merchant_house"] as Dictionary).deed_price_cp), "manor": int((tiers["hilltop_lord_manor"] as Dictionary).deed_price_cp),
		"good_armour": armour, "smithy_day": 2 * (wage + TradeSkills.MAX_SHIFT_BONUS_CP)}


## What a good of the purse sells for at a market (ValleySurfaces: 75% of its common price); 0 for a crafting stack.
static func good_cp(id: String) -> int:
	var g := StringName(id)
	if not ValleySurfaces.BASE_PRICES.has(g):
		return 0
	return int(ValleySurfaces.BASE_PRICES[g]) * ValleySurfaces.SELL_RATIO_BP / ValleySurfaces.BP


# ------------------------------------------------------------------ the run

## One run: ten sites of `run` on `world_seed`. Returns the row the doc's table and the test read.
static func run(spec: Dictionary, world_seed: int) -> Dictionary:
	var h := hero(String(spec.disc), world_seed)
	var sess: FakeSession = h.session
	var led: ItemLedger = h.led
	var gear: PlayerGear = h.gear
	var plans: Array = []
	var kinds: Array = spec.kinds
	for i in 10:
		plans.append(plan_of(String(kinds[i % kinds.size()]), tier_at(spec, i), world_seed, i))
	var by_id := {}
	for p: Dictionary in plans:
		by_id[String(p.site_id)] = p
	sess.roster = {plans_by_site_id = by_id, near_by_site_id = {}, slots_by_site_id = {}}
	SiteLoot._manifests.clear()
	var row := {"id": String(spec.id), "seed": world_seed, "disc": String(spec.disc), "tiers": "%d-%d" % [int(spec.tiers[0]), int(spec.tiers[1])],
		"used": 0, "play": 0, "read": 0, "trophy": 0, "sold": 0, "thrown": 0, "finds": 0, "coin": 0, "goods_cp": 0,
		"craft_stacks": 0, "bounty": 0, "sold_cp": 0, "uniques": 0, "used_names": [], "thrown_names": [], "sold_names": [], "trophy_names": [], "goods": {},
		"worst_ratio": 0.0, "worst_find": "", "best_find_power": 0.0, "best_find": "", "best_find_base": "", "sites": [], "grand": bool(spec.get("grand", false))}
	var p0 := protection(led, gear)
	for p: Dictionary in plans:
		var site := String(p.site_id)
		var rooms: Array = []
		var boss_room := ""
		for rw: Variant in (p.get("mission", {}) as Dictionary).get("rewards", []):
			if rw is Dictionary:
				if bool((rw as Dictionary).get("boss", false)):
					boss_room = String((rw as Dictionary).room)
				else:
					rooms.append(String((rw as Dictionary).room))
		var outs: Array = []
		for room: String in rooms:
			outs.append(SiteLoot.after_progress(sess, 0, site, "loot_reward", room, p, {ok = true, first = true, events = []}))
		# the boss slain (its hoard), then its room opened (nothing more)
		outs.append(SiteLoot.after_progress(sess, 0, site, "slay", "boss", p, {ok = true, first = true, events = ["boss_slain"]}))
		if boss_room != "":
			outs.append(SiteLoot.after_progress(sess, 0, site, "loot_reward", boss_room, p, {ok = true, first = true, events = []}))
		row.bounty = int(row.bounty) + 250        # ValleyCausalRipples 3B: 150 the boss slain + 100 the site cleared
		var site_cp := 0
		for o: Dictionary in outs:
			if o.is_empty():
				continue
			var mult := 10 if fault == "coin_x10" else 1
			site_cp += int(o.get("cp", 0)) * mult
			for gd: Dictionary in o.get("goods", []):
				var v := good_cp(String(gd.id))
				(row.goods as Dictionary)[String(gd.id)] = int((row.goods as Dictionary).get(String(gd.id), 0)) + int(gd.count)
				if v > 0:
					row.goods_cp = int(row.goods_cp) + v * int(gd.count) * mult
				else:
					row.craft_stacks = int(row.craft_stacks) + int(gd.count)
			for f: Dictionary in o.get("finds", []):
				_judge(led, gear, f, row)
		row.coin = int(row.coin) + site_cp
		(row.sites as Array).append({"kind": String(p.kind), "tier": int(p.tier), "cp": site_cp})
	row["protection0"] = snappedf(p0, 0.001)
	row["protection1"] = snappedf(protection(led, gear), 0.001)
	var inh := gear.in_hand()
	row["in_hand"] = inh.display_name if inh != null else ""
	row["purse"] = int(h.coin0) + int(row.coin) + int(row.goods_cp) + int(row.sold_cp)
	row["coin0"] = int(h.coin0)
	row["station"] = station_best(led)
	return row


static func _judge(led: ItemLedger, gear: PlayerGear, f: Dictionary, row: Dictionary) -> void:
	var it := led.get_item(0, int(f.get("item_id", 0)))
	if it == null:
		return
	row.finds = int(row.finds) + 1
	var cls := String(f.get("cls", ""))
	var m := SiteLootGrant.meta(it)
	if cls == "unique":
		row.uniques = int(row.uniques) + 1
	match cls:
		"tool", "chart", "keepsake":
			row.play = int(row.play) + 1
			return
		"lore":
			if String(m.get("book_teaches", "")) != "":
				row.play = int(row.play) + 1
			else:
				row.read = int(row.read) + 1
			return
		"relic":
			row.trophy = int(row.trophy) + 1
			(row.trophy_names as Array).append(it.display_name)
			return
	var k := GearCatalog.kind(it)
	if k == &"curio":
		row.trophy = int(row.trophy) + 1
		(row.trophy_names as Array).append(it.display_name)
		return
	# gear: beside the smith's best of its base
	if k in [&"weapon", &"shield", &"armour"]:
		var sb := smith_best(led.data, it.base_id, GearCatalog.is_focus(it))
		var pw := power(it)
		var ratio := pw / maxf(0.0001, float(sb.power))
		if ratio > float(row.worst_ratio):
			row.worst_ratio = snappedf(ratio, 0.001)
			row.worst_find = "%s (%s)" % [it.display_name, it.base_id]
		if k == &"weapon" and pw > float(row.best_find_power):
			row.best_find_power = snappedf(pw, 0.1)
			row.best_find = it.display_name
			row.best_find_base = it.base_id
	if _take_up(led, gear, it):
		row.used = int(row.used) + 1
		(row.used_names as Array).append(it.display_name)
		return
	var pays := floori(float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS)
	if pays >= SELL_MIN:
		row.sold = int(row.sold) + 1
		row.sold_cp = int(row.sold_cp) + pays
		(row.sold_names as Array).append("%s (%d cp)" % [it.display_name, pays])
	else:
		row.thrown = int(row.thrown) + 1
		(row.thrown_names as Array).append("%s (%d cp)" % [it.display_name, pays])


## Takes the piece up when it is better than what he has (and keeps it on); false when he would not.
static func _take_up(led: ItemLedger, gear: PlayerGear, it: ItemModel) -> bool:
	var k := GearCatalog.kind(it)
	if k == &"weapon":
		var fam := family(it)
		var best := 0.0
		for o: ItemModel in led.list_items(0):
			if o != it and GearCatalog.kind(o) == &"weapon" and family(o) == fam:
				best = maxf(best, dpm(o))
		if dpm(it) > best * BETTER:
			if fam == "melee" or gear.in_hand() == null or family(gear.in_hand()) == fam:
				gear.equip(it.item_id)
			return true
		return false
	if k == &"shield":
		var had := gear.worn("off_hand")
		if had == null or power(it) > power(had) * BETTER:
			gear.equip(it.item_id, "off_hand")
			return true
		return false
	var slots := GearCatalog.slots_for(it)
	if slots.is_empty():
		return false
	var where := String(slots[0])
	var before := protection(led, gear)
	var had_item := gear.worn(where)
	if gear.equip(it.item_id, where).get("ok", false) != true:
		return false
	var after := protection(led, gear)
	if (had_item == null and k == &"clothing") or after > before + BETTER_ARMOUR or (had_item == null and after >= before):
		return true
	# not better: put the old one back on
	if had_item != null:
		gear.equip(had_item.item_id, where)
	else:
		gear.unequip(where)
	return false
