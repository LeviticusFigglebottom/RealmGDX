extends SceneTree
## Cloud SK magic, a spell bound to a blade (docs/cloud/sk/MAGIC.md; game/magic/spell_binding.gd): the rules, on the duel
## bench's ground (sk_duel_rig.gd: a booted session, its ledger and purse, the valley's own swing and foes; no valley).
## What the table asks is asked of SpellBinding.check, bind and renew; blows are LivingValley's own melee swings. The live
## path by keys and cards is test_sk_magic_binding.gd. Seeded: levels, coin, iron, herbs, book pages, where the foe stands.
##   SB0  the data and the words are there; Storm is not among the schools
##   SB1  the table refuses: empty hands, a staff, a bow, a lent sword, no practice, no Touch written, no iron; nothing is taken
##   SB2  binding takes the iron and the herbs, names the blade, and keeps its Will out of the pool
##   SB3  a landed blow lays the touch, hurts a little more and spends one; a straw man, a shield and the air spend none
##   SB4  each school does on a blow what its touch does (Tide readies him for Storm, and shoves nobody); Rot bites the hand and stops at the bottom of the armour
##   SB5  hallowed steel: nothing to the living, the dead recoil and do not rise, and it is silent in a hand that used Rot today
##   SB6  a blade in a hand that does not hold its seal is plain steel; sold and bought back it wakes; let go, it is plain
##        for good and the Will is free, though the blade be gone
##   SB7  its blows run out, the Will comes back, it is filled again for less
##   SB8  two bindings a hand and no more; a new one on the same blade takes the old one's place
##   SB9  ledger and craft through a save's own JSON: the binding, the seal and the held Will; an older save, and rubbish
##   SB10 the law: Rot on a blade is forbidden under a ban, Flame only where it is feared or banned, Tide harms nobody
## Planted faults (SK_MAGIC_FAULT=<path in data/magic/walked.json>[=<json>], ";" between), each with the gate it must fail:
## binding.hold_will SB2, binding.charges=1 SB3 and SB7, binding.max_held=9 SB8, binding.level=0 SB1, bodies.blow.raw SB3,
## bodies.schools.rot.bite_hp SB4, bodies.blow.bite SB4, bodies.schools.sanctity.dead_from=0 SB5, law.feared_schools SB10,
## binding.schools=["heat"] SB0, binding.renew.cost SB7. SK_BIND_FAULT=seal: a blade answers any hand, SB6 must fail;
## SK_BIND_FAULT=save: the craft's list is left out of the save, SB9 must fail.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_binding_rules.gd

const Rig := preload("res://tests/sk/sk_duel_rig.gd")
const J := preload("res://tests/sk/sk_magic_journey.gd")
const S := 0

var checks := 0
var fails := 0
var rig: Rig
var c: SpellCraft
var led: ItemLedger
var fault := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _will() -> Dictionary:
	return rig.lv._valley_spells().will_of(rig.hero.actor_id)


func _iron() -> int:
	return rig.session.surfaces.goods_of(S, &"iron")


func _herbs() -> int:
	return StationCraft.flora_count(rig.session, S, "herbs")


func _stock() -> void:
	rig.session.surfaces.credit_goods(S, &"iron", 5 - _iron())
	StationCraft.add_flora(rig.session, S, "herbs", 20 - _herbs())
	rig.session.purse.reconcile(S)


func _levels(n: int) -> void:
	rig.book.seed_slot(S, {"levels": {"elements": n, "mysteries": n}})


func _left() -> int:
	return int(SpellBinding.of_item(SpellBinding.in_hand(c, S)).get("left", -1))


func _take(archetype: String, shield := "", cell := 1) -> ItemModel:
	rig.lv.action_equip_weapon_in_slot(cell, archetype, "steel", shield)
	var g: PlayerGear = rig.lv.valley_gear.gear        # (it comes to the hand by itself only in the cell in use)
	g.equip(int(g.quick(cell).get("item_id", 0)), "main_hand")
	return SpellBinding.in_hand(c, S)


## One outlaw (or the first of the dead) a step before the hero, whole, and the hero facing him.
func _foe(fight := "one") -> Dictionary:
	rig._seed = 3
	rig._t = 0.0
	rig._chain = [fight]
	rig._next()
	var hero := rig.hero
	hero.revive(Rig.AT + Vector3(0.0, 0.05, 0.0), 0.0)
	var f: Dictionary = rig._foes[0]
	_put(f)
	return f


func _put(f: Dictionary) -> void:
	var hero := rig.hero
	var at := hero.global_position + Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw)) * 1.2
	if f.has("ai"):
		f.cell = rig.lv.bones.world_to_cell(at)
		f.awake = true
	else:
		f["pos"] = at
		f["blocking"] = false
		(f["actor"] as Node3D).global_position = at


func _blow(f: Dictionary) -> Dictionary:
	_put(f)
	return rig.lv.action_perform_melee_swing(false)


func _hp(f: Dictionary) -> float:
	return (f.ai as MonsterAI).hp if f.has("ai") else float(f["hp"])


func _on(f: Dictionary) -> Array:
	return SpellField.of(rig.lv).statuses(String(f["id"])).keys()


func _run() -> void:
	J.plant()
	fault = OS.get_environment("SK_BIND_FAULT")
	rig = Rig.new()
	var err: String = await rig.setup(self, 1.0)
	if err != "":
		_gate("SB0", false, "the bench stands", err)
		quit(1)
		return
	c = rig.craft
	rig.become("sword", 0.0)
	led = rig.lv.valley_gear.gear.ledger
	_words()
	_refuses()
	_binds()
	_blows()
	_schools()
	_hallowed()
	_hands()
	_runs_out()
	_two()
	_saved()
	_law()
	print("sk_magic_binding_rules: %d checks, %d failed" % [checks, fails])
	rig.close()
	quit(1 if fails > 0 or checks < 11 else 0)


func _words() -> void:
	var miss: Array = []
	var words: Dictionary = c.words().get("binding", {})
	for sc: String in SpellBinding.rules().get("schools", []):
		if not words.has("on_blade_" + sc):
			miss.append(sc)
	for k: String in ["title", "title_spent", "bind", "renew", "loose", "loose_gone", "bound", "spent", "refuse_no_weapon", "refuse_staff", "refuse_shot", "refuse_loan",
			"refuse_level", "refuse_no_page", "refuse_full", "refuse_unknown", "refuse_goods"]:
		if String(words.get(k, "")) == "":
			miss.append(k)
	for part: Dictionary in [SpellBinding.rules().get("cost", {}), (SpellBinding.rules().get("renew", {}) as Dictionary).get("cost", {})]:
		for kind: String in part:
			for g: String in part[kind]:
				if not words.has("good_" + g) or (kind == "goods" and not ValleySurfaces.BASE_PRICES.has(StringName(g))) or (kind == "flora" and not g in StationCraft.FORAGE_FLORA):
					miss.append(g)
	_gate("SB0", miss.is_empty() and (SpellBinding.rules().get("schools", []) as Array).size() == 6 and not "charge" in SpellBinding.rules()["schools"], "words for every school and refusal; the price is in goods the valley sells", str(miss))


func _refuses() -> void:
	_stock()
	_levels(16)
	var got := {}
	var ask := func(k: String) -> void: got[k] = String(SpellBinding.check(c, S).reason)
	ask.call("no_page")
	c._table_slot = S
	c.bridge().compose_for_slot(S, "heat", "touch", [], {"rank": 1, "with_tutor": true}, true)
	c.bridge().compose_for_slot(S, "heat", "bolt", [], {"rank": 1, "with_tutor": true}, true)
	c._table_slot = -1
	ask.call("")
	var sword := SpellBinding.in_hand(c, S)
	sword.craft_spec[ValleyGear.LOAN_KEY] = "Ser Aldric"
	ask.call("loan")
	sword.craft_spec.erase(ValleyGear.LOAN_KEY)
	_levels(0)
	ask.call("level")
	_levels(16)
	rig.session.surfaces.credit_goods(S, &"iron", -_iron())
	rig.session.purse.reconcile(S)
	ask.call("goods")
	var h := _herbs()
	var no := SpellBinding.bind(c, S, 0)
	var shape := SpellBinding.bind(c, S, 1)            # (the bolt is no blow's)
	_stock()
	_take("spell_staff")
	ask.call("staff")
	_take("recurve_bow")
	ask.call("shot")
	rig.lv.valley_gear.gear.unequip("main_hand")
	ask.call("no_weapon")
	_take("arming_sword", "heater_shield")
	_gate("SB1", got.keys().all(func(k: String) -> bool: return got[k] == k) and not bool(no.ok) and String(shape.reason) == "no_page" and _herbs() == h and h >= 4 and c.bound(S).is_empty(),
		"the table refuses with its reason and takes nothing", str(got))


func _binds() -> void:
	_stock()
	var it := SpellBinding.in_hand(c, S)
	var was := [_iron(), _herbs(), float(_will().max), GearCatalog.title(it)]
	var r := SpellBinding.bind(c, S, 0)
	var w := _will()
	_gate("SB2", bool(r.ok) and int(r.minutes) == 120 and was[0] - _iron() == 1 and was[1] - _herbs() == 4 and _left() == int(SpellBinding.rules().charges)
		and is_equal_approx(float(w.max), was[2] - 16.0) and float(w.cur) <= float(w.max) and GearCatalog.title(it) == "%s, Flame bound (%d)" % [was[3], _left()] and HeroPlates.title_of(_loadout()) == GearCatalog.title(it),
		"iron, herbs and Will are taken; the blade is named for it", "iron %d->%d herbs %d->%d Will %.0f->%.0f '%s' on the HUD '%s'" % [was[0], _iron(), was[1], _herbs(), was[2], w.max, GearCatalog.title(it), HeroPlates.title_of(_loadout())])


func _loadout() -> Dictionary:
	rig.lv.valley_gear.sync(true)
	return rig.lv.weapon_loadout.get_active_loadout()


func _blows() -> void:
	var f := _foe()
	var full := _left()
	f["hp"] = 400.0
	f["max_hp"] = 400.0
	var h0 := _hp(f)
	var res := _blow(f)
	var extra := h0 - _hp(f) - float(res.get("damage", 0.0))
	var lit := _on(f)
	var spent := full - _left()
	var last: Dictionary = rig.lv.dungeon_fight().last_of(S).get("bound", {})
	var n := _left()
	SpellBinding.on_blow(rig.lv, S, {"hit": true, "target_kind": "dummy", "target_id": String(f.id)}, Vector3.FORWARD)
	var post := n - _left()
	SpellBinding.on_blow(rig.lv, S, {"hit": true, "blocked": true, "target_kind": "bandit", "target_id": String(f.id)}, Vector3.FORWARD)
	var shield := n - _left() - post
	f["pos"] = rig.hero.global_position + Vector3(0.0, 0.0, 30.0)
	(f["actor"] as Node3D).global_position = f["pos"]
	rig.lv.action_perform_melee_swing(false)
	var air := n - _left() - post - shield
	_gate("SB3", bool(res.get("hit", false)) and lit == ["burning"] and spent == 1 and String(last.get("school", "")) == "heat" and extra > 1.0 and extra < 6.0 and [post, shield, air] == [0, 0, 0],
		"a landed blow lays Flame and spends one; straw, shield and air spend none", "steel %.1f, Flame %.1f, %s; spent %d; post %d shield %d air %d" % [res.get("damage", 0.0), extra, lit, spent, post, shield, air])


## What a Storm bolt off the staff would do to him now.
func _storm(f: Dictionary) -> float:
	return float(SpellField.of(rig.lv).bolt_meets({"element": "charge", "damage": 20.0, "target_id": String(f.id), "position": f["pos"]}).damage)


func _schools() -> void:
	var got := {}
	var hero := rig.hero
	for sc: String in ["cold", "water", "earth", "rot"]:
		rig.bind_weapon(sc)
		var f := _foe()
		f["hp"] = 900.0
		f["max_hp"] = 900.0
		hero.vitals.hp = hero.vitals.max_hp
		_put(f)
		var at0: Vector3 = f["pos"]
		var storm0 := _storm(f) if sc == "water" else 0.0
		_blow(f)
		got[sc] = _on(f)
		if sc == "water":
			got["shoved"] = snappedf(((f["pos"] as Vector3) - at0).length(), 0.01)
			got["storm"] = snappedf(_storm(f) / storm0, 0.01)
		if sc == "rot":
			got["bite"] = hero.vitals.max_hp - hero.vitals.hp
			for _i in 6:
				_blow(f)
			got["rot_spent"] = int(SpellBinding.rules().charges) - _left()
			got["all_bites"] = hero.vitals.max_hp - hero.vitals.hp
			got["stain"] = c.rot_today(S)
	_gate("SB4", got["cold"] == ["chilled"] and got["water"] == ["wet"] and got["earth"] == ["off_balance"] and got["rot"] == ["rotted"] and float(got["shoved"]) < 0.05 and float(got["storm"]) > 1.2
		and is_equal_approx(got["bite"], 3.0) and got["rot_spent"] == 3 and is_equal_approx(got["all_bites"], 9.0) and got["stain"], "each school does its own; Rot bites and ends at the bottom of the armour", str(got))


func _hallowed() -> void:
	(c._st(S))["rot_day"] = -1
	rig.bind_weapon("sanctity")
	var full := _left()
	var f := _foe()
	f["hp"] = 400.0
	_blow(f)
	var living := full - _left()
	var d := _foe("bones")
	_blow(d)
	var dead := [_on(d), full - _left()]
	(d.ai as MonsterAI).hp = 1.0
	var felled := _blow(d)
	var stays: bool = not bool(d.alive) and float(d.rise_at) < 0.0
	var spent := full - _left()
	c.note_rot(S)
	var e := _foe("bones")
	_blow(e)
	var silent := full - _left() - spent
	(c._st(S))["rot_day"] = -1
	var plain := _foe("bones")                       # (without it, his bones wait to rise)
	c.let_go(S, String(SpellBinding.of_item(SpellBinding.in_hand(c, S)).seal))
	(plain.ai as MonsterAI).hp = 1.0
	_blow(plain)
	_gate("SB5", living == 0 and dead == [["awed"], 1] and bool(felled.get("defeated", false)) and stays and spent == 2 and silent == 0 and float(plain.rise_at) >= 0.0,
		"hallowed steel is for the dead, keeps them down, and is silent in a rotten hand", "living %d dead %s stays %s spent %d silent %d; plain steel: rises at %.1f" % [living, dead, stays, spent, silent, plain.rise_at])


func _hands() -> void:
	c._st(S)["bound"] = []
	var it := rig.bind_weapon("heat")
	var seal := String(SpellBinding.of_item(it).seal)
	var full := _left()
	c.let_go(S, seal)
	if fault == "seal":
		c._st(S)["bound"] = [{"seal": seal, "school": "heat"}]
	var f := _foe()
	f["hp"] = 400.0
	_blow(f)
	var strange := [full - _left(), _on(f)]
	c._st(S)["bound"] = [{"seal": seal, "school": "heat"}]
	led.remove_item(S, it.item_id)                    # sold: the keeper has the thing as ItemTrade keeps it
	var kept := it.to_save_dict()
	var gone := [SpellBinding.item_of(c, S, seal) == null, is_equal_approx(float(_will().max), _pool() - 16.0)]
	var again: ItemModel = ItemModel.from_dict(kept).item
	var iid := int(led.add_item(S, again).item_id)
	rig.lv.valley_gear.gear.equip(iid, "main_hand")
	var g := _foe()
	g["hp"] = 400.0
	_blow(g)
	var back := [full - _left(), _on(g)]
	led.remove_item(S, iid)
	var loosed := SpellBinding.loose(c, S, seal) and is_equal_approx(float(_will().max), _pool()) and c.bound(S).is_empty()
	_take("arming_sword", "heater_shield")
	var own := rig.bind_weapon("heat")
	SpellBinding.loose(c, S, String(SpellBinding.of_item(own).seal))
	_gate("SB6", strange == [0, []] and gone == [true, true] and back == [1, ["burning"]] and loosed and SpellBinding.of_item(own).is_empty(),
		"it answers only the hand that holds its seal, over a counter and back", "strange %s gone %s back %s let go %s" % [strange, gone, back, loosed])


func _pool() -> float:
	return ValleySpellCaster.sk_pool_max(rig.book, S)


func _runs_out() -> void:
	_stock()
	SpellBinding.bind(c, S, 0)
	var f := _foe()
	f["hp"] = 90000.0
	f["max_hp"] = 90000.0
	var n := 0
	while _left() > 0 and n < 40:
		_blow(f)
		n += 1
	var it := SpellBinding.in_hand(c, S)
	var spent := [n, _left(), is_equal_approx(float(_will().max), _pool()), GearCatalog.title(it).ends_with("Flame spent")]
	_blow(f)
	var i0 := _iron()
	var h0 := _herbs()
	var r := SpellBinding.renew(c, S)
	var twice := SpellBinding.renew(c, S)
	_gate("SB7", spent == [12, 0, true, true] and bool(r.ok) and int(r.minutes) == 60 and _iron() == i0 and h0 - _herbs() == 2 and _left() == 12 and is_equal_approx(float(_will().max), _pool() - 16.0)
		and String(twice.reason) == "nothing", "twelve blows, then the Will is his; filled again for two herbs", "%s then %s, %d left; again '%s'" % [spent, r.get("reason", ""), _left(), twice.reason])


func _two() -> void:
	_stock()
	var first := SpellBinding.in_hand(c, S)
	var axe := _take("great_dane_axe", "", 2)
	var b := SpellBinding.bind(c, S, 0)
	var two := c.bound(S).size()
	_take("ash_spear", "", 3)
	var third := SpellBinding.bind(c, S, 0)
	rig.lv.valley_gear.gear.equip(axe.item_id, "main_hand")
	var over := SpellBinding.bind(c, S, 0)
	_gate("SB8", bool(b.ok) and two == 2 and String(third.reason) == "full" and bool(over.ok) and c.bound(S).size() == 2 and c.holds(S, String(SpellBinding.of_item(first).seal)),
		"two bindings and no third; a new one takes the old one's place", "%d held, third '%s', over the old one %s" % [two, third.reason, over.ok])


func _saved() -> void:
	var axe := SpellBinding.in_hand(c, S)
	var was := SpellBinding.of_item(axe).duplicate()
	var d := c.to_dict(S)
	if fault == "save":
		d.erase("bound")
	var file: Dictionary = JSON.parse_string(JSON.stringify(d))
	for k: String in ["schema_version", "rot_day", "licence_until", "casts", "seals", "blade_day"]:
		file[k] = int(file[k])
	var lr := ItemLedger.load_json(led.data, led.save_json())      # (the ledger's own file words)
	var from_led: ItemModel = (lr.ledger as ItemLedger).get_item(S, axe.item_id) if lr.get("ledger") != null else null
	var c2 := SpellCraft.new()
	var ok := bool(c2.from_dict(S, file).ok) and c2.bound(S).size() == 2 and c2.holds(S, String(was.seal)) and not c2.new_seal(S, "heat") in c.bound(S).map(func(r: Dictionary) -> String: return r.seal)
	var old := SpellCraft.new()
	old.from_dict(S, {"schema_version": 1, "schools": ["cold"], "forms": []})
	var bad := SpellBinding.clean({"school": "heat", "left": 9999, "k_m": 99999, "seal": "x"})
	_gate("SB9", ok and from_led != null and SpellBinding.clean(SpellBinding.of_item(from_led)) == was and old.bound(S).is_empty() and old.knows(S, "schools", "cold")
		and int(bad.left) == 12 and int(bad.k_m) == 1500 and SpellBinding.clean({"school": "charge", "left": 3}).is_empty(), "the binding, its seal and the held Will come through a save; an old save has none; rubbish is bounded",
		"%s ledger %s %s" % [was, lr.get("ok", false), c2.bound(S)])


func _law() -> void:
	var v := func(reg: String, sc: String) -> String: return MagicLaw.verdict(reg, {"substance": sc, "form": "blow"}, false)
	var got := [v.call("banned", "rot"), v.call("feared", "rot"), v.call("feared", "heat"), v.call("banned", "water"), v.call("feared", "water"), v.call("free", "rot")]
	_gate("SB10", got == ["forbidden", "forbidden", "forbidden", "forbidden", "", ""], "a feared or banned school on a blade is what the law says of any spell that hurts", str(got))
