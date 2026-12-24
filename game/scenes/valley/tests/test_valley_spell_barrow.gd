extends SceneTree
## ws6b gate: a cast in the barrow costs Will (INBOX_B 07:00). The Hollowbone Barrow (ws8b) stands at
## ValleyWorld.DUNGEON_WORLD_OFFSET, far from every cottage, so ValleySpellCaster finds no matter site there
## ("no matter here": the bolt's matter is the barrow's own). Will used to be spent only by a site's MagicSystem, so a
## cast in the barrow was free. Now the caster charges Will on every cast:
##   B1  Flame, Tide and Storm bolts at a goblin in the barrow each cost their spell's price in the valley (data/magic/walked.json "will"), with no
##       matter site; the other slot's Will is untouched.
##   B2  Casting on and on in the barrow overcasts into debt and is then refused with "not enough will" (cast_refused,
##       for that slot), never below -50 % of the pool (MagicSystem's rule).
##   B3  Will comes back after 3 s without a cast, in the barrow (the caster's clock, not a site's).
##   B4  At a cottage the same Flame bolt costs the same Will once (the site's MagicSystem does not charge it again)
##       and lands on the site.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_spell_barrow.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const Barrow := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const P0 := 7001
const P1 := 7002

var checks := 0
var fails := 0


func _initialize() -> void:
	var data := MagicData.new().load_all()
	var holder := Node3D.new()
	root.add_child(holder)
	var main := Barrow.build()
	var best := DungeonBestiary.new()
	holder.add_child(best)
	var vol: VoxelVolume = (main.built as Dictionary).volume
	var dsz := vol.get_size()
	best.setup(main.built, main.reach, int(main.seed), ValleyWorld.DUNGEON_WORLD_OFFSET,
		Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5), false)
	var gob := Barrow.first(best, "goblin_tribe")
	var gob_w := best.cell_to_world(Vector3(gob.cell)) + Vector3(0.0, 1.0, 0.0)
	var stand := Barrow.stand_at_range(main.reach, Vector3i(gob.cell), 2.5, 5.0, 3.0)
	var hero_w := best.cell_to_world(Vector3(stand))
	print("barrow goblin at %s, hero at %s" % [gob_w, hero_w])

	var c := ValleySpellCaster.new().setup({data = data})
	c.sync_build = true
	c.plan_sites = [Rig.SITE]           # the valley's cottage rows: none near the barrow
	root.add_child(c)
	c.register_player(0, P0, 0, func() -> Vector3: return hero_w)
	c.register_player(1, P1, 0, func() -> Vector3: return hero_w + Vector3(1.0, 0.0, 0.0))
	var refused := []
	c.cast_refused.connect(func(ps: int, sp: String, why: String) -> void: refused.append([ps, sp, why]))
	var w1_before := float(c.will_of(P1).cur)

	# B1: each substance costs its own Will, with no site
	var costs := []
	for i in 3:
		c.select_spell(0, i)
		var before := float(c.will_of(P0).cur)
		var out := c.cast(0, hero_w + Vector3(0, 1.4, 0), gob_w)
		var want := c._row_cost(data.spell(String(ValleySpellCaster.SPELLS[i].bolt)))     # the valley's price (walked.json will)
		costs.append([String(ValleySpellCaster.SPELLS[i].name), before - float(c.will_of(P0).cur), want, out.why, out.matter])
	var b1 := costs.all(func(e: Array) -> bool: return is_equal_approx(float(e[1]), float(e[2])) and String(e[3]) == "no matter here" and not bool(e[4]))
	_ok(b1 and c.sites.is_empty(), "B1: in the barrow each bolt costs its spell's Will with no matter site (name, spent, price, why, matter) %s" % [costs])
	_ok(is_equal_approx(float(c.will_of(P1).cur), w1_before), "B1: the other slot's Will is untouched (%.1f)" % float(c.will_of(P1).cur))

	# B2: on and on, into debt, then refused for that slot
	c.select_spell(0, 2)                # Storm: 9 Will
	var n := 0
	var low := float(c.will_of(P0).cur)
	while refused.is_empty() and n < 40:
		c.cast(0, hero_w + Vector3(0, 1.4, 0), gob_w)
		low = minf(low, float(c.will_of(P0).cur))
		n += 1
	var wmax := float(c.will_of(P0).max)
	_ok(not refused.is_empty() and int(refused[0][0]) == 0 and String(refused[0][2]) == "not enough will" and low >= -0.5 * wmax and low < 0.0,
		"B2: after %d more Storm bolts the slot overcast into debt (low %.1f of %.0f) and the next is refused: %s" % [n, low, wmax, refused])
	var at_refusal := float(c.will_of(P0).cur)

	# B3: Will comes back in the barrow after 3 s without a cast (the caster's own clock)
	for k in 60 * 13:
		c.tick(1.0 / 60.0)
	var back := float(c.will_of(P0).cur)
	_ok(back > at_refusal + 5.0, "B3: 13 s later Will is coming back in the barrow (%.1f -> %.1f)" % [at_refusal, back])
	_ok(c.sites.is_empty(), "B3: still no matter site woke for the barrow")

	# B4: at a cottage the same bolt costs the same Will once, and lands on the site
	var r: RefCounted = Rig.new()
	r.setup({}, null, data)
	var site: ValleyMatterSite = r.site
	r.player(0, P0, r.yard(1.5, 4.0))
	r.caster.select_spell(0, 0)
	var wb := float(r.caster.will_of(P0).cur)
	var out2: Dictionary = r.cast_at(0, r.door_low_world())
	r.run(60)
	var spent := wb - float(r.caster.will_of(P0).cur)
	var magic: MagicSystem = r.caster.magic_of[site.site_id]
	_ok(bool(out2.matter) and is_equal_approx(spent, r.caster._row_cost(data.spell("ember_dart"))) and not magic.log.is_empty(),
		"B4: at the cottage Flame costs %.1f Will once (price %d) and lands on the site (%d impacts)" % [spent, int(r.caster._row_cost(data.spell("ember_dart"))), magic.log.size()])
	r.free_all()
	root.remove_child(c)
	c.free()
	holder.free()
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + what)
