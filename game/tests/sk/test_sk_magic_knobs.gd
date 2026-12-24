extends SceneTree
## Cloud SK magic, spec G125: the New Journey rules of magic reach the walked valley's teachers, books and practice, by the
## road a journey takes (config_overrides -> ValleySession.boot -> SpellCraft / SkillBook / ItemSources). No valley is built.
##   KN0  with the defaults nothing moves: prices, minutes, practice, boards as the data has them
##   KN1  magic.prevalence none, or systems.magic off: nobody teaches, no shrine and no tome; rare is dearer, everywhere cheaper
##   KN2  magic.lore_density: 0 leaves no teacher, no shrine and no tome (boards, chests, graves); 0.5 dearer and fewer
##        tomes, 3 cheaper and more
##   KN3  magic.learning_speed: practice in the two skills of magic and in nothing else, and shorter lessons
##   KN4  magic.schools: a school left out is neither taught nor read
##   KN5  magic.spellmaking tutor_only: said by the craft (the cards: test_sk_magic_knobs_live)
## Planted: SK_KNOB_FAULT=<knob> takes that rule out of the journey after it was set: its own check fails.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_knobs.gd

class Stand extends Node:
	var session: ValleySession
	var local_slot := 0


const TOMES: Array[String] = ["kit.tome_earth", "kit.tome_sigil", "kit.tome_mantle"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("sk_magic_knobs: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


func _boot(ov: Dictionary) -> Dictionary:
	var s := ValleySession.new()
	var use := ov.duplicate()
	use.erase(OS.get_environment("SK_KNOB_FAULT"))
	var r := s.boot({"seed": 4, "player_slots": [0], "jump_in_year": 1, "config_overrides": use})
	var lv := Stand.new()
	lv.session = s
	root.add_child(lv)
	var b := ValleySkillBookLife.new().ensure(lv)
	b.seed_slot(0, {"levels": {"elements": 30, "mysteries": 30, "trade": 0}})
	s.surfaces.credit_coin(0, 1000)
	return {"ok": bool(r.get("ok", false)), "s": s, "b": b, "c": SpellCraft.of(s)}


func _gain(b: SkillBook, skill: String) -> float:
	var at := b.xp(0, skill)
	b.practise(0, skill, 4.0)
	return b.xp(0, skill) - at


## Tomes among a year's boards of thirty towns, and in 400 chests and 400 graves.
func _books(w: Dictionary) -> Dictionary:
	var s: ValleySession = w.s
	var lore := SpellCraft.lore_of(s)
	var out := {"boards": 0, "chests": 0, "graves": 0}
	for place in 30:
		for week in 52:
			for e: Dictionary in ItemSources.shop_plan("market", place, week, 4, 900, "", "", lore):
				out.boards += int("kit." + String(e.base) in TOMES)
	var data: CraftingData = s.m9_world.item_ledger.data
	for who in 400:
		var ctx := GearMaker.context(s, who)
		for it: ItemModel in ItemSources.make_all(ItemSources.chest_plan(3, who, 4)["plan"], data, ctx):
			out.chests += int(it.base_id in TOMES)
		var g := GearMaker.make(data, "bandages", ctx)      # stands for a find of the hoard's own roll
		if g != null:
			g.base_id = "grave_goods"
			g.craft_key = who + 1
			out.graves += int(ItemSources.real_thing(g, data, "barrow_hoard", ctx).base_id in TOMES)
	return out


func _run() -> void:
	var w := _boot({})
	var c: SpellCraft = w.c
	var cold := c.row("schools", "cold")
	var terms := {"regard": 0, "band": 1, "pace": 1.0, "refuses": ""}
	var at := c.check(0, "schools", "cold", "tutor", terms)
	var books := _books(w)
	var g0 := {"elements": _gain(w.b, "elements"), "mysteries": _gain(w.b, "mysteries"), "trade": _gain(w.b, "trade")}
	_gate("KN0", w.ok and at.ok and int(at.price_cp) == int(cold.price_cp) and int(at.minutes) == int(cold.minutes) and not c.by_tutor_only()
		and int(books.boards) > 0 and int(books.chests) > 0 and int(books.graves) > 0, "the defaults move nothing", "%s %s" % [at, books])

	var wn := _boot({"magic.prevalence": "none"})
	var none: SpellCraft = wn.c
	var off: SpellCraft = _boot({"systems.magic": false}).c
	var bn := _books(wn)
	var rare: SpellCraft = _boot({"magic.prevalence": "rare"}).c
	var many: SpellCraft = _boot({"magic.prevalence": "everywhere"}).c
	var p := [int(many.check(0, "schools", "cold", "tutor", terms).price_cp), int(at.price_cp), int(rare.check(0, "schools", "cold", "tutor", terms).price_cp)]
	_gate("KN1", none.taught_at("tutor").is_empty() and none.taught_at("alley").is_empty() and none.taught_at("table").is_empty() and none.taught_at("shrine").is_empty() and off.taught_at("shrine").is_empty() and off.taught_at("table").is_empty()
		and int(bn.boards) + int(bn.chests) + int(bn.graves) == 0
		and not bool(none.check(0, "schools", "cold", "tutor", terms).ok) and p[0] < p[1] and p[1] < p[2], "prevalence: none teaches nobody and leaves no tome, rare is dear, everywhere cheap", p)

	var w0 := _boot({"magic.lore_density": 0.0})
	var w05 := _boot({"magic.lore_density": 0.5})
	var w3 := _boot({"magic.lore_density": 3.0})
	var b0 := _books(w0)
	var b05 := _books(w05)
	var b3 := _books(w3)
	p = [int((w3.c as SpellCraft).check(0, "schools", "cold", "tutor", terms).price_cp), int(at.price_cp), int((w05.c as SpellCraft).check(0, "schools", "cold", "tutor", terms).price_cp)]
	_gate("KN2", ["tutor", "table", "shrine", "alley"].all(func(pl: String) -> bool: return (w0.c as SpellCraft).taught_at(pl).is_empty())
		and int(b0.boards) + int(b0.chests) + int(b0.graves) == 0 and p[0] < p[1] and p[1] < p[2]
		and int(b05.boards) < int(books.boards) and int(books.boards) < int(b3.boards) and int(b05.chests) < int(books.chests) and int(b05.graves) < int(books.graves),
		"lore_density: 0 has no teacher and no tome, 0.5 fewer and dearer, 3 more and cheaper", "%s 0: %s 0.5: %s 1: %s 3: %s" % [p, b0, b05, books, b3])

	var f := _boot({"magic.learning_speed": 2.0})
	var g2 := {"elements": _gain(f.b, "elements"), "mysteries": _gain(f.b, "mysteries"), "trade": _gain(f.b, "trade")}
	_gate("KN3", is_equal_approx(g2.elements, 2.0 * g0.elements) and is_equal_approx(g2.mysteries, 2.0 * g0.mysteries) and is_equal_approx(g2.trade, g0.trade) and float(g0.trade) > 0.0
		and int((f.c as SpellCraft).check(0, "schools", "cold", "tutor", terms).minutes) * 2 == int(at.minutes)
		and int((f.c as SpellCraft).check_tome(0, "tome_earth").minutes) * 2 == int(c.check_tome(0, "tome_earth").minutes), "learning_speed 2: magic learned twice as fast, and nothing else", "%s -> %s" % [g0, g2])

	var few: SpellCraft = _boot({"magic.schools": ["heat", "water", "charge", "sanctity"]}).c
	_gate("KN4", few.taught_at("tutor").is_empty() and not few.taught_at("shrine").is_empty() and String(few.check_tome(0, "tome_earth").reason) == "school_off"
		and bool(c.check_tome(0, "tome_earth").ok), "a school the journey leaves out is neither taught nor read", few.check_tome(0, "tome_earth"))
	_gate("KN5", (_boot({"magic.spellmaking": "tutor_only"}).c as SpellCraft).by_tutor_only(), "tutor_only reaches the craft")
