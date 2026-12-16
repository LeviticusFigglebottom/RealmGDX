extends SceneTree
## WS6 gate: NPC firefighting in the valley (owner decision 8, GAME_PLAN §8 #8; the inn's FireResponse brain).
## A woodpile stands in a Belorgard cottage's yard. The same Flame cast sets it alight, twice, same seed:
##   CREW:    three residents in the yard (two Bold, one Timid) and the cottage's water butt;
##   CONTROL: nobody but the caster.
## Checks: at least one resident switches to firefighting (fetch / throw) and the Timid one flees; buckets are thrown
## (each an attributed MatterSim water paint); the fire is reduced with the crew: it burns less of the pile than in
## the control (solid cells lost). Also reported, not gated: the summed fire intensity (hot-spot weight) near the pile,
## which is NOT lower with the crew (wet wood smoulders longer), and how long until the pile is out.
## Why a woodpile and not the house: against a cottage whose door and front are fully alight, a two-bucket crew makes
## no measurable difference (README "Fire crew"); a yard fire is the fire a bucket crew can fight.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_fire_crew.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
## sim.fire_response_delay_s (schema default 20 s): residents act this long after first seeing a fire. 4 s keeps the
## test short; the brain and the numbers are the same at any delay.
const RESPONSE_DELAY_S := 4.0
const P_ACTOR := 1
const BOLD_1 := 11
const BOLD_2 := 13
const TIMID := 12
const TICKS := 1200                 # 40 s of matter time

var checks := 0
var fails := 0


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	var data := MagicData.new().load_all()
	var crew := _scenario(reg, data, true)
	var ctrl := _scenario(reg, data, false)
	print("CREW    %s" % [crew.brief])
	print("CONTROL %s" % [ctrl.brief])
	_ok(crew.fighters >= 1, "at least one resident switched to firefighting (%d fetched or threw water)" % crew.fighters)
	_ok(crew.timid_fled, "the Timid resident fled")
	_ok(crew.throws >= 1, "buckets were thrown (%d throws)" % crew.throws)
	_ok(ctrl.throws == 0 and ctrl.fighters == 0, "control: nobody fought the fire")
	_ok(crew.lost < ctrl.lost, "the fire is reduced with the crew: it burned %d cells of the woodpile against %d in the control" % [crew.lost, ctrl.lost])
	print("FIRE_CREW lost crew=%d control=%d (%.0f%%) of %d | burn_sum crew=%.0f control=%.0f | throws=%d fighters=%d" % [crew.lost, ctrl.lost,
		100.0 * float(crew.lost) / maxf(1.0, float(ctrl.lost)), crew.base, crew.burn_sum, ctrl.burn_sum, crew.throws, crew.fighters])
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _scenario(reg: MatterRegistry, data: MagicData, with_crew: bool) -> Dictionary:
	var r: RefCounted = Rig.new()
	r.setup({"sim.fire_response_delay_s": RESPONSE_DELAY_S}, reg, data)
	var site: ValleyMatterSite = r.site
	# a woodpile in the yard: 0.8 x 0.5 x 0.6 m of split wood, 2.5 m out from the door and 2 m to the side
	var c0 := site.region.cell_of(site.yard(2.0, 2.5))
	var lo := Vector3i(c0.x - 6, site.ground_y, c0.z - 4)
	var hi := Vector3i(c0.x + 6, site.ground_y + 7, c0.z + 4)
	site.region.paint_box(0, lo, hi, "wood", false)
	site.region.settle(2)
	var pile := site.region.cell_to_world(Vector3(lo + hi) * 0.5 + Vector3(0.5, 0.5, 0.5))
	var base := int(site.region.count_box(lo, hi).solid)
	r.player(0, P_ACTOR, r.yard(-1.0, 5.5))
	if with_crew:
		r.caster.add_resident(BOLD_1, r.yard(-3.0, 5.0), {bold = 80})
		r.caster.add_resident(BOLD_2, r.yard(-1.5, 6.0), {bold = 70})
		r.caster.add_resident(TIMID, r.yard(4.5, 4.0), {bold = 20})
	r.caster.select_spell(0, 0)
	r.cast_at(0, site.to_world(pile))
	var fighters := {}
	var timid_fled := false
	var burn_sum := 0.0
	for k in TICKS:
		r.run(1)
		for id: int in site.fire.intents:
			var kind: StringName = site.fire.intents[id].kind
			if kind == &"fetch" or kind == &"throw":
				fighters[id] = true
			if id == TIMID and kind == &"flee":
				timid_fled = true
		if k % 10 == 0:
			for h: Dictionary in site.region.hot_spots(256):
				if (h.pos as Vector3).distance_to(pile) <= 1.5:
					burn_sum += float(h.w) / 0.6
	var left := int(site.region.count_box(lo, hi).solid)
	var out := {fighters = fighters.size(), timid_fled = timid_fled, throws = site.fire.throws, burn_sum = burn_sum,
		lost = base - left, base = base,
		brief = "fighters %s throws %d pile %d -> %d burn_sum %.0f fires %d deeds %s" % [fighters.keys(), site.fire.throws, base, left,
			burn_sum, site.watch.fires.size(), r.caster.deed_log.map(func(d: Dictionary) -> String: return "%s(%d)" % [d.kind_name, d.agent])]}
	r.free_all()
	return out


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)
