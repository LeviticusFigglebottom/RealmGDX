extends SceneTree
## Cloud DB part 3 (docs/cloud/db/LOOT.md): the manifest is bounded and deterministic, and the grant goes through the
## ledger with the world's memory. Headless, no scene (a stand-in session holds a real ItemLedger and SiteDungeonSave).
##   LM1 every kind (25) at every tier (1..6) on 6 seeds: no room, site or hoard passes its caps (SiteLootRoller.violations)
##   LM2 the same plan and seed give the same manifest; other seeds give other ones
##   LM3 planted fault "no_caps" lifts the caps: the cap check goes red (a hoard that showers junk is caught)
##   LM4 the dragon's hoard is the biggest prize in the game, and still inside the ceilings
##   LG1 a room's slice goes into the ledger by add_site_find: meant things with a maker and a past, coin, goods
##   LG2 a unique found is gone from the world: a second site that would give it gives another or nothing; never two
##   LG3 every set's pieces are worn together (distinct body slots) and the set turns more of its blow (PlayerGear.turned)
##   LG4 a tool already in the pack is not given twice
##   LG5 a keepsake's promise is kept in the save; return_keepsake gives it home for the reward; a sold one is settled
##   LG6 the save round-trips the loot rows; a save with no loot keeps the old shape
##   LG7 the key ring opens one key lock a site without its key; the grapnel opens a door from the barred side
##   LG9 claim_unique / unique_taken: the one registry other parts (bosses) call before minting a named thing
##   LG8 the boss hoard is granted once: on boss_slain; the boss room opened after gives nothing more
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_loot_roller.gd

const KINDS := ["barrow", "catacomb", "cave", "mine", "ruin_hideout", "sunken_temple", "delve_hold", "spire", "sewer",
	"warren", "flooded_depth", "lava_depth", "lair", "crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette",
	"smugglers_cove", "haunted_manor", "ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]
const REWARD_KINDS := ["hoard", "cache", "relic", "lore"]
const FACTIONS := ["", "bandits", "restless_dead", "beasts", "cult", "goblins", "no_such_faction"]

var fails := 0
var passes := 0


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
	var keys := {"harl_tenpenny": 501, "wendel_marsh": 502, "odile_vane": 503, "tessa_road": 504, "vela_loom": 505,
		"torwald_reed": 506, "edyth_barrow": 507, "orin_forge": 508}
	var log: Array = []
	var store := FakeStore.new()
	func ensure() -> Object:
		return store
	func person_by_key(k: String) -> int:
		return int(keys.get(k, 0))
	func record(slot: int, kind: StringName, opts: Dictionary) -> Dictionary:
		log.append({"slot": slot, "kind": String(kind), "opts": opts})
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


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


static func plan_of(kind: String, tier: int, seed_i: int, faction: String = "") -> Dictionary:
	var rules: Dictionary = DataRoot.load_json("dungeons/site_rules.json")
	var n := int(((rules.tiers as Dictionary)[str(tier)] as Dictionary).rewards[1])
	var rw: Array = []
	for i in n:
		rw.append({room = "r%d" % i, level = i % tier, kind = REWARD_KINDS[(i + seed_i) % REWARD_KINDS.size()], tier = 1 + i % tier, secret = i < 2})
	rw.append({room = "boss", level = tier - 1, kind = "hoard", tier = tier + 1, secret = false, boss = true})
	return {site_id = "site_%s_%d_%d" % [kind, tier, seed_i], kind = kind, tier = tier, faction = faction, mission = {rewards = rw, secrets = [
		{id = "sec0", edge = "e1", room = "r0", level = 0, tell = "draught"}], shortcut = {edge = "e9"}}}


func _initialize() -> void:
	var cat := SiteLootCatalog.get_default()
	# LM1 / LM2 / LM4
	var bad: Array[String] = []
	var n_sites := 0
	var things := 0
	var cp_all := 0
	var boss_max := {}
	var det_ok := true
	var differ := 0
	for kind: String in KINDS:
		for tier in range(1, 7):
			for s in 6:
				var plan := plan_of(kind, tier, s, FACTIONS[s % FACTIONS.size()])
				var m := SiteLootRoller.manifest(plan, 1000 + s, cat)
				n_sites += 1
				for v: String in SiteLootRoller.violations(m, cat):
					bad.append("%s t%d s%d: %s" % [kind, tier, s, v])
				things += int(m.totals.things) + int(m.totals.boss_things)
				cp_all += int(m.totals.cp) + int(m.totals.boss_cp)
				boss_max[kind] = maxi(int(boss_max.get(kind, 0)), int(m.totals.boss_cp))
				if s < 2:
					var m2 := SiteLootRoller.manifest(plan, 1000 + s, cat)
					det_ok = det_ok and JSON.stringify(m) == JSON.stringify(m2)
					if JSON.stringify(SiteLootRoller.manifest(plan, 5000 + s, cat)) != JSON.stringify(m):
						differ += 1
	for b: String in bad.slice(0, 8):
		print("     " + b)
	_ok(bad.is_empty(), "LM1 %d sites (25 kinds x 6 tiers x 6 seeds) all inside their caps; %.1f meant things and %d cp a site on average" % [n_sites, float(things) / n_sites, cp_all / n_sites])
	_ok(det_ok and differ > 200, "LM2 the same plan and seed give the same manifest; %d of 300 differ on another seed" % differ)
	SiteLootRoller.fault = "no_caps"
	var red := 0
	for kind: String in ["bandits_none", "barrow", "dragon_roost", "mine"]:
		var m := SiteLootRoller.manifest(plan_of(kind, 6, 1, "bandits"), 1001, cat)
		red += 1 if not SiteLootRoller.violations(m, cat).is_empty() else 0
	SiteLootRoller.fault = ""
	_ok(red == 4, "LM3 planted fault no_caps: the cap check goes red on %d of 4 sites" % red)
	var dragon := int(boss_max.get("dragon_roost", 0))
	var others := 0
	for k: String in boss_max:
		if k != "dragon_roost":
			others = maxi(others, int(boss_max[k]))
	_ok(dragon > others * 2 and dragon <= cat.cap("ceiling_hoard_cp"), "LM4 the dragon's hoard (%d cp) beats every other boss hoard (%d) and keeps under the ceiling %d" % [dragon, others, cat.cap("ceiling_hoard_cp")])

	# the grant, on a stand-in session with a real ledger and save
	var sess := FakeSession.new()
	var led := ItemLedger.new(null, 7, 105, 1440 * 3)
	sess.m9_world.item_ledger = led
	led.join_player(0, 1000, "Hero")
	var save := SiteDungeonSave.register(sess)
	var plan := plan_of("barrow", 4, 3, "restless_dead")
	var plan2 := plan_of("barrow", 4, 4, "restless_dead")
	sess.roster = {plans_by_site_id = {String(plan.site_id): plan, String(plan2.site_id): plan2, "site_far": plan_of("cave", 2, 1)}, near_by_site_id = {}, slots_by_site_id = {}}
	var coin0 := int(led.slot_state(0).coin)
	var sl := {room = "r0", cp = 40, goods = [{id = "luxury", count = 1}], finds = [{cls = "unique", id = "u_sorrowmere", alts = ["u_lanternjaw"]},
		{cls = "set", id = "warden:warden_helm", alts = []}]}
	var g := SiteLoot._grant(sess, 0, plan, sl, save, cat)
	var it: ItemModel = led.get_item(0, int((g.item_ids as Array)[0])) if not (g.item_ids as Array).is_empty() else null
	var looted := false
	if it != null:
		for ev: Dictionary in it.history:
			looted = looted or (String(ev.kind) == "looted" and String(ev.details).length() > 20)
	print("     %s" % " ".join(PackedStringArray(g.lines)))
	_ok(bool(g.ok) and it != null and it.display_name == "Sorrowmere" and it.maker_name != "" and looted and it.promoted
		and int(led.slot_state(0).coin) == coin0 + 40 and (led.slot_state(0).commodities as Dictionary).has("luxury|fresh|common"),
		"LG1 add_site_find: %s by %s, with its past; +40 cp in the ledger; the goods stacked" % [it.display_name if it != null else "?", it.maker_name if it != null else "?"])
	# LG2: the same unique from another site
	var g2 := SiteLoot._grant(sess, 0, plan2, {room = "r1", cp = 0, goods = [], finds = [{cls = "unique", id = "u_sorrowmere", alts = ["u_lanternjaw"]}]}, save, cat)
	var g3 := SiteLoot._grant(sess, 0, plan2, {room = "r2", cp = 0, goods = [], finds = [{cls = "unique", id = "u_sorrowmere", alts = []}]}, save, cat)
	var n_sorrow := 0
	for i2: ItemModel in led.list_items(0):
		n_sorrow += 1 if String(SiteLootGrant.meta(i2).get("id", "")) == "u_sorrowmere" else 0
	_ok(n_sorrow == 1 and String((g2.finds as Array)[0].id) == "u_lanternjaw" and (g3.finds as Array).is_empty() and (g3.lines as Array).has(cat.text("gone_unique"))
		and SiteLootBook.is_taken(save, "u_sorrowmere"), "LG2 a unique is found once: the next site gives its alternate, the one after a clean outline in the dust")
	# LG3: sets worn together
	var set_ok := true
	var ward_seen := 0.0
	var gear := PlayerGear.new(led, 0)
	for sid: String in SiteLootCatalog._ids(cat.section("sets")):
		var lp := ItemLedger.new(null, 9, 105, 100)
		lp.join_player(0, 1, "Tester")
		var slots_used := {}
		var pieces: Array = (cat.section("sets")[sid] as Dictionary).pieces
		for p: Dictionary in pieces:
			var made := SiteLootGrant.make(lp, cat, {cls = "set", id = "%s:%s" % [sid, p.id]}, "s", "a place", 1, "Tester")
			var r := lp.add_item(0, made)
			var sl_for := GearCatalog.slots_for(made)
			var free := ""
			for es: String in sl_for:
				if not slots_used.has(es):
					free = es
					break
			if free == "":
				set_ok = false
				print("     %s: %s has no free body slot (%s)" % [sid, p.base, str(sl_for)])
				continue
			slots_used[free] = true
			set_ok = set_ok and bool(lp.submit_command(0, "equip_item", {"item_id": int(r.item_id), "equip_slot": free}).get("ok", false))
		var ward_t := String((cat.section("sets")[sid] as Dictionary).ward)
		var w := SiteLoot.ward(lp, 0, "cut" if ward_t == "all" else ward_t)
		ward_seen = maxf(ward_seen, w)
		set_ok = set_ok and w > 0.0 and w <= float(cat.rules.set_ward.max) + 0.0001
		var pg := PlayerGear.new(lp, 0)
		set_ok = set_ok and pg.turned("torso", "cut" if ward_t == "all" else ward_t) >= w
	_ok(set_ok and ward_seen > 0.05, "LG3 all %d sets are worn together and turn more of their blow (up to %.2f)" % [cat.section("sets").size(), ward_seen])
	# LG4: a tool not twice
	var t1 := SiteLoot._grant(sess, 0, plan, {room = "r3", cp = 0, goods = [], finds = [{cls = "tool", id = "t_lantern", alts = []}]}, save, cat)
	var t2 := SiteLoot._grant(sess, 0, plan2, {room = "r3", cp = 0, goods = [], finds = [{cls = "tool", id = "t_lantern", alts = []}]}, save, cat)
	_ok((t1.finds as Array).size() == 1 and (t2.finds as Array).is_empty() and SiteLoot.holds_tool(sess, 0, "lantern"), "LG4 the lantern is given once; the second is not")
	# LG5: keepsakes
	var k := SiteLoot._grant(sess, 0, plan, {room = "r4", cp = 0, goods = [], finds = [{cls = "keepsake", id = "k_barrow_locket", alts = []}]}, save, cat)
	var pr := SiteLootBook.promises(save, 0)
	var coin1 := int(led.slot_state(0).coin)
	var back := SiteLoot.give_back(sess, 0, 507, "k_barrow_locket")
	var kid_item := int((k.item_ids as Array)[0]) if not (k.item_ids as Array).is_empty() else 0
	_ok(pr.has("k_barrow_locket") and bool(back.get("ok", false)) and led.get_item(0, kid_item) == null
		and int(led.slot_state(0).coin) == coin1 + int(cat.row("keepsakes", "k_barrow_locket").get("reward_cp", 0)) and String(pr.k_barrow_locket.state) == "returned"
		and String((sess.deeds.log.back() as Dictionary).kind) == "Gift", "LG5 the locket's owner is promised; given back: +%d cp, a Gift deed, the promise kept" % int(cat.row("keepsakes", "k_barrow_locket").get("reward_cp", 0)))
	var k2 := SiteLoot._grant(sess, 0, plan2, {room = "r5", cp = 0, goods = [], finds = [{cls = "keepsake", id = "k_reed_badge", alts = []}]}, save, cat)
	led.remove_item(0, int((k2.item_ids as Array)[0]))
	var st := SiteLoot.settle(sess, 0)
	_ok(st.size() == 1 and String(st[0].state) == "sold" and String((sess.deeds.log.back() as Dictionary).kind) == "Betray", "LG5 a keepsake gone from the pack unreturned is settled as sold: a Betray deed against its owner")
	# LG6: save round trip
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(save.save_shared_dict())
	twin.from_dict(0, save.to_dict(0))
	var blank := SiteDungeonSave.new()
	blank.visit_level(0, "x", 0)
	_ok(twin.state_hash() == save.state_hash() and JSON.stringify(save.save_shared_dict()).contains("u_sorrowmere") and JSON.stringify(save.to_dict(0)).contains("k_barrow_locket")
		and not JSON.stringify(blank.save_shared_dict()).contains("loot") and not JSON.stringify(blank.to_dict(0)).contains("loot"),
		"LG6 the loot rows round-trip; a save without loot keeps the old shape")
	# LG7: the key ring and the grapnel
	SiteLoot._grant(sess, 0, plan, {room = "r6", cp = 0, goods = [], finds = [{cls = "tool", id = "t_key_ring", alts = []}, {cls = "tool", id = "t_grapnel", alts = []}]}, save, cat)
	var a := SiteLoot.tool_steps(sess, plan, {}, 0, "lock:L1", {ok = false, why = "no_key", steps = []})
	var b2 := SiteLoot.tool_steps(sess, plan, {}, 0, "lock:L2", {ok = false, why = "no_key", steps = []})
	var c := SiteLoot.tool_steps(sess, plan, {}, 0, "oneway:e9", {ok = false, why = "barred_from_this_side", steps = []})
	_ok(bool(a.ok) and str(a.steps) == str([["open_lock", "L1"]]) and not bool(b2.ok) and String(b2.text) != ""
		and bool(c.ok) and (c.steps as Array).size() == 2, "LG7 the key ring opens one lock a site, the grapnel a barred door (and the shortcut behind it)")
	var lan := SiteLoot.lantern_line(sess, 0, plan, 0)
	_ok(lan.contains("draught"), "LG7 the lantern tells the level's hidden way: %s" % lan)
	# LG9: the one registry of uniques: another part claims a name; the site unique of that name is never minted
	var c1 := SiteLoot.claim_unique(sess, "Rimeglass", "boss:frost_wyrm")
	var c2 := SiteLoot.claim_unique(sess, "u_rimeglass", "elsewhere")
	var c3 := SiteLoot.claim_unique(sess, "Frostbane Runeblade", "boss:wight")
	var ri := SiteLoot._grant(sess, 0, plan_of("ice_cavern", 2, 1), {room = "r7", cp = 0, goods = [], finds = [{cls = "unique", id = "u_rimeglass", alts = []}]}, save, cat)
	_ok(c1 and not c2 and c3 and SiteLoot.unique_taken(sess, "frostbane runeblade") and SiteLoot.unique_taken(sess, "u_rimeglass") and (ri.finds as Array).is_empty(),
		"LG9 claim_unique / unique_taken: a name claimed by another part is taken once, and the site never mints it")
	# LG8: the boss hoard, once: on boss_slain, then its room gives nothing more
	var bplan := plan_of("lair", 3, 2, "great_beast")
	var bsite := String(bplan.site_id)
	var n0 := led.list_items(0).size()
	var bs := SiteLoot.after_progress(sess, 0, bsite, "slay", "2/boss/cave_bear", bplan, {ok = true, first = true, events = ["boss_slain"]})
	var n1 := led.list_items(0).size()
	var br := SiteLoot.after_progress(sess, 0, bsite, "loot_reward", "boss", bplan, {ok = true, first = true, events = ["looted"]})
	print("     " + " ".join(PackedStringArray(bs.get("lines", []))))
	_ok(bool(bs.get("boss", false)) and n1 - n0 == (bs.finds as Array).size() and (bs.finds as Array).size() >= 1 and SiteLootBook.boss_taken(save, bsite)
		and (br.finds as Array).is_empty() and (br.lines as Array).has(cat.text("boss_taken")) and led.list_items(0).size() == n1,
		"LG8 the boss slain gives the kind's hoard (%d things, %d cp) once; its room then says it is already yours" % [(bs.finds as Array).size(), int(bs.cp)])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
