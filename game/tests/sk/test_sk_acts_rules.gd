extends SceneTree
## Cloud SK acts (docs/cloud/sk/ACTS.md), the count and the acts that are no weapon's: each at the rule that carries it,
## with the perk and with the other side of the same tier (the planted fault), on a real ValleySession with no scene, or
## on a body and a field of the test's own. The way there by keys from New Journey is test_sk_acts.gd.
##   ACTR0  the count: every one of the 400 perks is marked an act or a number, the mark agrees with what it does, and
##          every skill has an act by level 50; a mark taken off in a copy (the planted fault) is caught
##   ACTR1  athletics.act_climb: a jump at a 1.5 m wall ends on top of it; without it, or without wind, at its foot; a
##          house wall (2.4 m) is climbed by nobody
##   ACTR2  elements.act_blood: with the Will gone the spell goes for health; not the last of it; not for other schools
##   ACTR3  roguery.act_purse: from behind, once a person a day, three a day; not to their face; who saw it can name him
##   ACTR4  charm.act_word: let go a day; broken, a quarter more and no second word; paid, it is as before; not for blood
##   ACTR5  smithing.act_melt: the spare weapon and a sack of charcoal become a bar; what he holds or stole does not
##   ACTR6  the road: outlaws may be waylaid (not the watch), wayfarers may be sold to; both are choices the road's own
##          rules carry out; surprised men start the fight reeling
##   ACTR7  stewardship.act_ahead: four weeks now, no rent for four weeks, paid back if he is turned out; it is saved
##   ACTR8  engineering.act_own_hands: a stage with no wage, a day longer
##   ACTR9  tactics.act_line: hold stands the line until a foe is on it, charge sends it in; one order in six seconds;
##          a broken line hears nobody
##   ACTR10 medicine.act_dress: only a fallen member within reach, and he stands on the next tick
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_acts_rules.gd

const GH := preload("res://scenes/valley/sk/hooks/sk_hooks_grit.gd")
const DT := 1.0 / 60.0
const AT := Vector3(30.0, 0.0, 30.0)

var checks := 0
var fails := 0


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null


class Field:
	extends Node3D
	var session: Object = null
	var local_slot := 0
	var player_actor: RigActor = null
	var combat_encounters: ValleyCombatEncounters = null


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Slot 0 of `s`'s book with `perk` chosen, or the other side of its tier.
func _choose(s: Object, perk: String, other := false) -> SkillBook:
	var b := SkillBook.of(s)
	var p: Dictionary = b.perks[perk]
	var side := String(p["side"])
	b.unregister_slot(0)
	b.register_slot(0)
	b.seed_slot(0, {"levels": {String(p["skill"]): int(p["tier"]) * b.tier_step()}})
	b.choose(0, String(p["skill"]), int(p["tier"]), side if not other else ("b" if side == "a" else "a"))
	return b


func _fake(perk: String, other := false) -> FakeSession:
	var s := FakeSession.new()
	s.game_session = GameSession.new(7, "sk-acts", false)
	_choose(s, perk, other)
	return s


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"seed": 11, "player_slots": [0]})
	if not bool(r.get("ok", false)):
		push_error("no session: %s" % str(r))
	return s


## What is wrong with the marks of `b`'s perks: [] when each says what it is and every skill has an act by tier 2.
static func marks_wrong(b: SkillBook) -> Array:
	var bad := []
	var acts := {}
	for pid: String in b.perks:
		var p: Dictionary = b.perks[pid]
		var is_act := false
		for e: Dictionary in p.get("effects", []):
			is_act = is_act or (b.effect_keys.get(String(e["key"]), {}) as Dictionary).has("act")
		if String(p.get("kind", "")) != ("act" if is_act else "number"):
			bad.append(pid)
		if is_act and int(p["tier"]) <= 2:
			acts[String(p["skill"])] = true
	for sk: String in b.skill_order:
		if not acts.has(sk):
			bad.append(sk + " has no act by level 50")
	return bad


func _run() -> void:
	await process_frame
	_count()
	await _climb()
	_blood()
	var s := _boot()
	_purse(s)
	_word(s)
	_melt(s)
	_road(s)
	_rent(s)
	_own_hands(s)
	await _line_and_dressing()
	print("SK acts rules: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _count() -> void:
	var b := SkillBook.new()
	b.load_data()
	var n := {"act": 0, "number": 0}
	for pid: String in b.perks:
		var k := String((b.perks[pid] as Dictionary).get("kind", ""))
		n[k] = int(n.get(k, 0)) + 1
	var bad := marks_wrong(b)
	var c := SkillBook.new()
	c.load_data()
	(c.effect_keys["medicine.act_dress"] as Dictionary).erase("act")
	var planted := marks_wrong(c)
	_gate("ACTR0", b.perks.size() == 400 and bad.is_empty() and int(n["act"]) + int(n["number"]) == 400 and planted.has("medicine_2a") and planted.has("medicine has no act by level 50"),
		"all 400 perks are marked act or number as they are, and every skill has an act by level 50; a mark taken away is caught",
		"%s wrong %s planted %s" % [str(n), str(bad), str(planted)])


# ------------------------------------------------------------------ the wall

func _box(parent: Node, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	parent.add_child(body)
	body.position = at


func _climb() -> void:
	var w := Node3D.new()
	root.add_child(w)
	_box(w, Vector3(200.0, 1.0, 200.0), Vector3(0.0, -0.5, 0.0))
	for i in 3:
		_box(w, Vector3(4.0, 1.5, 4.0), Vector3(10.0 * i, 0.75, 4.0))
	_box(w, Vector3(4.0, 2.4, 4.0), Vector3(30.0, 1.2, 4.0))
	await physics_frame
	var mat := StandardMaterial3D.new()
	var out := {}
	for i in 4:
		var mode: String = ["perk", "other side", "no wind", "house wall"][i]
		var sess := _fake("athletics_2b", mode == "other side")
		var a := RigWorld.spawn_actor(w, Vector3(10.0 * i, 0.05, 1.2), 0.0, mat, mat, RigParts.villager(), &"blade", 7400 + i)
		a.standalone = false
		a.slot = 0
		a.athletic_mods = GH.body_mods(SkillBook.of(sess), 0)
		if mode == "no wind":
			a.vitals.stamina = 5.0
		var low := a.vitals.stamina
		for k in 90:
			if mode == "no wind":
				a.vitals.stamina = minf(a.vitals.stamina, 5.0)
			a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "ahead": true})
			if k in [10, 45]:
				a.command(&"jump")
			a.tick(DT)
			low = minf(low, a.vitals.stamina)
			await physics_frame
		out[mode] = [snappedf(a.global_position.y, 0.01), a.wall_steps, snappedf(low, 0.1), a.vitals.max_stamina]
	w.queue_free()
	_gate("ACTR1", float(out["perk"][0]) > 1.4 and int(out["perk"][1]) == 1 and float(out["perk"][2]) <= float(out["perk"][3]) - RigActor.WALL_STAMINA + 3.0
		and float(out["other side"][0]) < 0.9 and float(out["no wind"][0]) < 0.9 and float(out["house wall"][0]) < 0.9,
		"athletics.act_climb: a jump at a 1.5 m wall ends on top, for wind; not without the perk, not winded, and no house is climbed", str(out))


# ------------------------------------------------------------------ blood

func _blood() -> void:
	var out := {}
	for mode: String in ["perk", "other side", "nearly dead", "tide"]:
		var sess := _fake("elements_2a", mode == "other side")
		var c := ValleySpellCaster.new().setup({})
		c.register_player(0, 7, 0, func() -> Vector3: return Vector3.ZERO)
		c._session_w = weakref(sess)
		var hp := {"v": 17.0 if mode == "nearly dead" else 80.0}
		c.blood_fn = func(_slot: int, cost: float, pay: bool) -> bool:
			if float(hp["v"]) - cost < SkActs.BLOOD_LEAVES:
				return false
			if pay:
				hp["v"] = float(hp["v"]) - cost
			return true
		c.select_spell(0, 1 if mode == "tide" else 0)
		var w := c.will_of(7)
		w.cur = -float(w.max) * ValleySpellCaster.sk_debt_floor(c.sk_book(), 0, String(c.spell_of(0).school))
		var short := c.will_short(0)
		var hp0 := float(hp["v"])
		var r := c.charge_will(7, String(c.spell_of(0).bolt))
		out[mode] = {"short": short, "why": String(r.why), "hp": hp0 - float(hp["v"]), "will_fell": float(w.cur) < -float(w.max) * 0.651}
		c.free()
	_gate("ACTR2", out["perk"]["why"] == "" and not bool(out["perk"]["short"]) and float(out["perk"]["hp"]) >= 5.0 and float(out["perk"]["hp"]) <= 25.0 and not bool(out["perk"]["will_fell"])
		and out["other side"]["why"] != "" and float(out["other side"]["hp"]) == 0.0 and out["nearly dead"]["why"] != "" and float(out["nearly dead"]["hp"]) == 0.0 and out["tide"]["why"] != "",
		"elements.act_blood: the spell the Will cannot pay for goes for health (5 to 25), never the last of it, and never for a school of the other skill", str(out))


# ------------------------------------------------------------------ the town

func _purse(s: ValleySession) -> void:
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood")
	dl.advance_to_hour(11)
	_choose(s, "roguery_2a")
	var ids: Array = []
	for k: String in ["vela_loom", "wendel_marsh", "hilda_brewer", "torwald_reed", "garren_pike", "lyra_fenwick"]:
		var id := dl.person_by_key(k)
		if id != 0 and int(dl.store.persons[id].wealth / 65536) > 0:
			ids.append(id)
	var at := Vector3(5.0, 0.0, 5.0)
	var back := func(id: int, faces := Vector3.BACK) -> Dictionary:
		return {"id": id, "pos": at + Vector3(0.0, 1.6, 1.0), "facing": faces, "awake": true}
	var c0 := s.surfaces.coin_of(0)
	var face := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[0], Vector3.FORWARD)])
	var none := dl.pick_purse(0, at, Vector3.FORWARD, [back.call(ids[0])])
	var c1 := s.surfaces.coin_of(0)
	var got := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[0])])
	var c2 := s.surfaces.coin_of(0)
	var twice := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[0])])
	var knows: bool = not dl.store.info_row(int(ids[0]), int(got.get("event", 0))).is_empty()
	var seen := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[1]), {"id": ids[2], "pos": at + Vector3(4.0, 1.6, 0.0), "facing": Vector3.LEFT, "awake": true}])
	var third := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[2])])
	var fourth := dl.pick_purse(0, at, Vector3.BACK, [back.call(ids[3])])
	_gate("ACTR3", face["error"] == "facing" and none["error"] == "none" and c1 == c0 and bool(got["ok"]) and c2 - c1 == int(got["coin"]) and int(got["coin"]) >= 1 and int(got["coin"]) <= ValleyDeeds.PURSE_MAX
		and not knows and (got["witnesses"] as Array).is_empty() and twice.get("error", "") == "again" and bool(seen["ok"]) and (seen["witnesses"] as Array).has(ids[2])
		and bool(third["ok"]) and fourth.get("error", "") == "again",
		"roguery.act_purse: from behind, unseen, the coin is his and nobody has a name; a bystander has; never to their face, never the same purse twice, three a day",
		"face %s none %s coin %d..%d victim knows %s seen by %s fourth %s" % [face.get("error"), none.get("error"), c1, c2, str(knows), str(seen.get("witnesses")), str(fourth.get("error", "ok"))])


func _word(s: ValleySession) -> void:
	var law := ValleyLaw.of(s)
	var theft := [{"crime_id": 1, "ev": 0, "kind": "Theft", "subtype": "", "bounty": 40}]
	var blood := [{"crime_id": 2, "ev": 0, "kind": "Assault", "subtype": "", "bounty": 40}]
	_choose(s, "charm_2b", true)
	var without := law.may_give_word(0, theft)
	_choose(s, "charm_2b")
	var may := law.may_give_word(0, theft)
	var for_blood := law.may_give_word(0, blood)
	var due0 := law.fine_due(0, theft)
	law.give_word(0)
	var holds := law.holds_watch(0, Vector3.ZERO, Vector3.ZERO)
	var due1 := law.fine_due(0, theft)
	var kept: Dictionary = law.to_dict(0)
	var again := ValleyLaw.new()
	again.session = s
	again.from_dict(0, kept)
	var saved := again.word_holds(0)
	s.deeds.advance_minutes(ValleyLaw.WORD_MINUTES + 1)
	var over := law.word_holds(0)
	var due2 := law.fine_due(0, theft)
	var second := law.may_give_word(0, theft)
	law.answer_charges(0, theft)
	_gate("ACTR4", not without and may and not for_blood and holds and saved and due1 == due0 and not over and due2 == roundi(float(due0) * 1.25) and not second
		and law.may_give_word(0, theft) and not law.to_dict(0).has("word_until"),
		"charm.act_word: a day's grace on his word (kept in the save); broken, a quarter more and no second word; paid, all as before; nobody takes a word for blood",
		"due %d %d %d holds %s saved %s second %s" % [due0, due1, due2, str(holds), str(saved), str(second)])


func _melt(s: ValleySession) -> void:
	var sc := StationCraft.of(s)
	var led: ItemLedger = s.m9_world.item_ledger
	var g := PlayerGear.of(s, 0)
	var ctx := GearMaker.context(s, 5, "poor")
	var made := ItemSources.make_all([{"base": "wpn.blade.arming", "opts": {"tier": "iron"}, "salt": 1}, {"base": "wpn.short.knife", "opts": {"tier": "iron"}, "salt": 2},
		{"base": "wpn.short.dagger", "opts": {"tier": "iron"}, "salt": 3}], led.data, ctx)
	for it: ItemModel in made:
		g.take_new(it, false)
	g.equip(made[0].item_id)
	s.surfaces.credit_goods(0, &"timber", 1 - int(s.surfaces.player_state(0)["inventory"].get("timber", 0)))
	var iron0 := int(s.surfaces.player_state(0)["inventory"].get("iron", 0))
	var n0 := led.list_items(0).size()
	_choose(s, "smithing_2a", true)
	var none := sc.scrap_piece(s, 0)
	var refused := sc.sell_item(s, 0, "forge", 0)          # (his own knife is no piece made at this forge: the buyer has no use for it)
	_choose(s, "smithing_2a")
	var mine := sc.scrap_piece(s, 0)                       # (the start's own knife, or none: these three are still another's)
	for it: ItemModel in made:
		it.owner_of_record = 0
	var cmd := GameCommand.make(0, &"station_sell", {"station": "forge", "melt": true}, 0, 1)
	cmd.slot = 0
	var r := sc.handle(s, cmd)
	var iron1 := int(s.surfaces.player_state(0)["inventory"].get("iron", 0))
	var left := led.list_items(0).size()
	var short := sc.handle(s, cmd)
	_gate("ACTR5", none == null and made.size() == 3 and not made.has(mine) and not bool(refused["ok"]) and bool(r["ok"]) and int(r.get("melted_id", 0)) != made[0].item_id and iron1 == iron0 + 1 and left == n0 - 1
		and g.in_hand() != null and g.in_hand().item_id == made[0].item_id and String(short.get("error", "")) == "short",
		"smithing.act_melt: a spare weapon and a sack of charcoal are a bar of iron; what he holds and what is another's stays; no charcoal, no melt; without the perk nothing", "%s then %s; pack %s" % [str(r), str(short), str(led.list_items(0).map(func(i: ItemModel) -> String: return "%s %s %s" % [i.base_id, GearCatalog.tier_of(i), i.is_stolen()]))])


func _ids(rows: Array) -> Array:
	return rows.map(func(c: Dictionary) -> String: return String(c["id"]))


func _road(s: ValleySession) -> void:
	_choose(s, "scouting_2b", true)
	var plain := _ids(WildEncounters.sk_choices(s, 0, "highwaymen"))
	_choose(s, "scouting_2b")
	var lie := WildEncounters.sk_choices(s, 0, "highwaymen")
	var watch := _ids(WildEncounters.sk_choices(s, 0, "patrol"))
	var folk := _ids(WildEncounters.sk_choices(s, 0, "pilgrims"))
	var sf := s.surfaces
	sf.credit_goods(0, &"grain", 7)
	_choose(s, "trade_2b", true)
	var no_sale := _ids(WildEncounters.sk_choices(s, 0, "pilgrims"))
	_choose(s, "trade_2b")
	var sale := WildEncounters.sk_choices(s, 0, "pilgrims")
	var thieves := _ids(WildEncounters.sk_choices(s, 0, "highwaymen"))
	var c0 := sf.coin_of(0)
	var g0 := int(sf.player_state(0)["inventory"].get("grain", 0))
	if not sale.is_empty():
		var wild := WildEncounters.new()
		wild.apply_effects(_lv(s), 0, {"kind": "pilgrims", "vars": {}, "facts": {}}, String(sale[0]["id"]), WildEncounters._base_effects(sale[0]))
	var c1 := sf.coin_of(0)
	var g1 := int(sf.player_state(0)["inventory"].get("grain", 0))
	var each := sf.sell_price_for(0, &"grain")
	_gate("ACTR6", plain.is_empty() and _ids(lie) == ["sk_ambush"] and bool(lie[0].get("fight", false)) and lie[0].has("won") and float(lie[0]["odds"]["base"]) < 1.0 and int(lie[0]["minutes"]) == 60
		and watch.is_empty() and folk.is_empty() and no_sale.is_empty() and _ids(sale) == ["sk_peddle"] and thieves.is_empty() and c1 - c0 == 3 * each and g0 - g1 == 3 and not String(sale[0]["label"]).contains("{"),
		"scouting.act_ambush before outlaws only, never the watch; trade.act_peddle before wayfarers only: three measures at the stall's own price", "%s | %s | %d cp for %d" % [str(lie), str(sale), c1 - c0, g0 - g1])


func _lv(s: Object) -> Field:
	var f := Field.new()
	f.session = s
	return f


func _rent(s: ValleySession) -> void:
	var h := ValleyHomes.of(s)
	var bid := 8000000901
	h.houses["acts"] = {"site": "acts", "bid": bid, "label": "a house", "row": {}, "lot": [900, 900, 1100, 1100]}
	h._order.append("acts")
	var reg := h.deeds_book().register_property({"building_id": bid, "settlement_id": maxi(1, h.hub_settlement_id()), "settlement_name": "x", "label": "a house", "building_type": "cottage",
		"lot": [900, 900, 1100, 1100], "storeys": 1, "plan_seed": 1, "condition": "new", "deed_value": 200, "upkeep_cp": 0, "min_standing": 0, "available_for_sale": true, "storage_chest_id": "acts", "npc_owner_id": 0})
	if not bool(reg.get("ok", false)):
		_gate("ACTR7", false, "the house is on the town's book", str(reg))
		return
	(h.deeds_book().properties[bid] as Dictionary)["owner_slot"] = 0
	var hs := h.home_state(0, bid)
	hs["sets"] = 1
	hs["lodger"] = "Wat"
	_choose(s, "stewardship_2b", true)
	var without := h.may_ask_ahead(0, bid)
	_choose(s, "stewardship_2b")
	var rent := h.rent_of(0, bid)
	var c0 := h.purse_of(0)
	var r := h.ask_ahead(0, bid)
	var c1 := h.purse_of(0)
	var twice := h.may_ask_ahead(0, bid)
	var again := ValleyHomes.new()
	var saved: Dictionary = h.to_dict(0)
	again.from_dict(0, saved)
	var kept := int(again.home_state(0, bid).get("ahead", 0))
	var got: Array = []
	for _w in 5:
		var b0 := h.purse_of(0)
		h._week(0)
		got.append(h.purse_of(0) - b0)
	var full: int = got[4] - got[0]
	h.ask_ahead(0, bid)
	var c2 := h.purse_of(0)
	h.evict(0, bid)
	var back := c2 - h.purse_of(0)
	_gate("ACTR7", not without and bool(r["ok"]) and c1 - c0 == roundi(float(rent) * 3.0) and not twice and kept == 4 and got[0] == got[3] and full == rent and back == roundi(float(rent) * 3.0)
		and String(hs["lodger"]) == "",
		"stewardship.act_ahead: four weeks at a quarter off now, no rent for four weeks, then rent again; turned out early he is paid back; the save keeps it",
		"rent %d now %d weeks %s back %d kept %d" % [rent, c1 - c0, str(got), back, kept])


func _own_hands(s: ValleySession) -> void:
	var out := {}
	for mode: String in ["builders", "own hands", "other side"]:
		if mode != "builders":
			s = _boot()                                        # (one homestead a journey: each way of raising it on its own)
		var f := _lv(s)
		var hm := ValleyHomestead.new()
		f.add_child(hm)
		_choose(s, "engineering_2a", mode == "other side")
		hm.host = f
		f.local_slot = 3                                       # (the clock and the body are the scene's: not this slot's here)
		hm.state[0] = ValleyHomesteadSave.make_slot(0, "", {}, -1, 0, "", 0)
		s.surfaces.credit_coin(0, 500)
		s.purse.reconcile(0)
		var p := hm.choose(0, "plan:plot_cottage")
		(hm.state[0] as Dictionary)["pile"] = {"stone": 200, "timber": 200, "iron": 200}
		var c0 := s.surfaces.coin_of(0)
		var r := hm.choose(0, "hire" if mode == "builders" else "own_hands")
		var days := 0
		while bool(r["ok"]) and hm.stage(0) == 0 and days < 9:
			days += 1
			hm._work_day(0)
		out[mode] = {"plan": bool(p["ok"]), "ok": bool(r["ok"]), "paid": c0 - s.surfaces.coin_of(0), "days": days, "valid": ValleyHomesteadSave.validate(hm.state[0])}
		f.free()
	_gate("ACTR8", bool(out["builders"]["ok"]) and int(out["builders"]["paid"]) > 0 and bool(out["own hands"]["ok"]) and int(out["own hands"]["paid"]) == 0
		and int(out["own hands"]["days"]) == int(out["builders"]["days"]) + 1 and not bool(out["other side"]["ok"]) and out["own hands"]["valid"] == "",
		"engineering.act_own_hands: the stage goes up with no wage, a day later than the builders'; not without the perk", str(out))


# ------------------------------------------------------------------ the field

func _line_and_dressing() -> void:
	var f := Field.new()
	f.session = _fake("tactics_2b")
	root.add_child(f)
	_box(f, Vector3(200.0, 1.0, 200.0), Vector3(0.0, -0.5, 0.0))
	var enc := ValleyCombatEncounters.new()
	f.add_child(enc)
	f.combat_encounters = enc
	enc._brain = CombatBrain.new(3)
	enc._wolf_tokens = enc._brain.new_token_pool("normal")
	enc._init_shared_resources()
	for nm: String in ["_encounters_root", "_projectiles_root", "_loot_root", "_vfx_root"]:
		var n := Node3D.new()
		enc.add_child(n)
		enc.set(nm, n)
	enc._tokens = enc._pool_for(0)
	var vb := ValleyBattle.of(f)
	vb.set_process(false)
	var man := func(id: String, side: int, at: Vector3) -> Dictionary:
		var r := enc.spawn_battle_fighter({"id": id, "display_name": id, "kind": "soldier", "faction": "x", "archetype": "arming_sword", "material_tier": "iron", "shield_kind": "",
			"hp": 100.0, "poise": 60.0, "pos": at, "side": "a" if side == 0 else "b", "friendly": side == 0, "brain_id": "bandit_skirmisher"})
		vb.soldiers[id] = {"side": side, "dead": false, "fled": false}
		return r
	var a1: Dictionary = man.call("a1", 0, AT)
	var a2: Dictionary = man.call("a2", 0, AT + Vector3(3.0, 0.0, 0.0))
	var b1: Dictionary = man.call("b1", 1, AT + Vector3(0.0, 0.0, 20.0))
	vb.battle = {"slot": 0, "closed": false, "routed": "", "t0": 0.0, "center": AT, "realm_names": ["x", "y"]}
	vb.sim_time = 100.0
	var hold := vb.line_order(0, "hold")
	var stood := String(a1["state"]) == "idle" and not bool(a1["aggro"]) and bool(vb.battle["advanced"])
	b1["pos"] = AT + Vector3(0.0, 0.0, 4.0)
	vb._stand_line(false)
	var met := bool(a1["aggro"]) and String(a1["state"]) == "chase"
	b1["pos"] = AT + Vector3(0.0, 0.0, 20.0)
	vb._stand_line(false)
	var stood_again := not bool(a1["aggro"]) and not bool(a2["aggro"])
	var hoarse := vb.line_order(0, "charge")
	vb.sim_time += 7.0
	var charge := vb.line_order(0, "charge")
	var went := bool(a1["aggro"]) and bool(a2["aggro"]) and String(a2["state"]) == "chase"
	var other := vb.line_order(0, "follow")
	vb.sim_time += 7.0
	vb.battle["routed"] = "a"
	var broken := vb.line_order(0, "hold")
	vb.battle["routed"] = ""
	f.session = _fake("tactics_2b", true)
	var without := vb.line_order(0, "hold")
	_gate("ACTR9", hold and stood and met and stood_again and not hoarse and charge and went and not other and not broken and not without,
		"tactics.act_line: hold stands the line until a foe is within reach, charge sends every man in; six seconds between orders, a broken line hears nobody, nor any without the perk",
		str([hold, stood, met, stood_again, hoarse, charge, went, other, broken, without]))

	# ACTR6's other half: men waylaid start the fight reeling
	var wild := WildEncounters.new()
	wild._surprise(f, {"fighters": ["b1"]})
	_gate("ACTR6b", String(b1["state"]) == "staggered" and is_equal_approx(float(b1["stagger_t"]), WildEncounters.AMBUSH_REEL_S), "waylaid men start the fight on their heels", str(b1["stagger_t"]))

	# ---- the dressing
	f.session = _boot()
	var wb := ValleyWarBand.of(f)
	wb.auto_tick = false
	var band := wb.band()
	band.ensure_slot(0)["members"].append(WarBandActs.member("m1"))
	band.ensure_slot(0)["members"].append(WarBandActs.member("m2"))
	wb.bodies["0:m1"] = {"slot": 0, "pos": AT + Vector3(1.5, 0.0, 0.0), "down_t": 1.0}
	wb.bodies["0:m2"] = {"slot": 0, "pos": AT + Vector3(1.0, 0.0, 0.0), "down_t": 0.0}
	for m: Dictionary in band.members(0):
		m["down"] = String(m["id"]) == "m1"
	var near := wb.downed_near(0, AT, SkActs.DRESS_REACH_M)
	var far := wb.downed_near(0, AT + Vector3(9.0, 0.0, 0.0), SkActs.DRESS_REACH_M)
	wb.stand_member(0, "m1")
	_gate("ACTR10", String(near.get("id", "")) == "m1" and far.is_empty() and float(wb.bodies["0:m1"]["down_t"]) > 1000.0 and float(wb.bodies["0:m2"]["down_t"]) == 0.0,
		"medicine.act_dress: the fallen one within reach (not the one on his feet beside him), and he has lain long enough now", str(near.get("id", "")))
	f.queue_free()
	await process_frame
	await process_frame


class WarBandActs:
	static func member(id: String) -> Dictionary:
		return {"id": id, "name": id, "num": 1, "hp": 10.0, "max_hp": 100.0, "down": false, "source": "retainer", "kind": "sword", "move_speed": 3.0}
