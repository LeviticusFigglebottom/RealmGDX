extends SceneTree
## M2 gates "burning a door opens a route" and "fire spreads to flammables and NPCs react" (owner decision 8),
## plus the attribution chain from one cast to every consequence (P1: physics -> deed -> world).
## A player casts `ember_dart` (heat x bolt) at the cottage's front door. Nothing else is scripted:
##   - the door's planks ignite, burn to ash and fall; its iron straps fall when nothing holds them; the
##     doorway gets a person-sized gap -> MatterWatch.route_opened;
##   - flames reach the haystack beside the door and the villager standing at it;
##   - a Bold villager fetches water from the trough and throws it, a Timid one flees (FireResponse default);
##   - Deeds: Arson (on detection), Vandalism (the door), Wound (the villager), BuildingDamaged, all with the
##     player as agent; Extinguish for the bucket thrower when the fire is out.
## Run: godot --headless --path game --script res://magic/tests/test_door_burn.gd   (exit code = failures)

const H := preload("res://magic/tests/harness.gd")
const P := 1
const BOLD := 11
const TIMID := 12
const BYSTANDER := 13


func _initialize() -> void:
	var h: RefCounted = H.new()
	h.setup()
	var fx = h.fx
	fx.fire.drive_bodies = true
	h.body(P, fx.yard(1.5, 4.0), true)
	h.body(BOLD, fx.yard(-3.0, 5.0), false, {traits = {bold = 80}})
	h.body(TIMID, fx.yard(3.0, 2.5), false, {traits = {bold = 20}})
	var hay: Vector3 = fx.region.cell_to_world(fx.haystack)
	h.body(BYSTANDER, Vector3(hay.x + 0.55, fx.yard(0, 0).y, hay.z))
	fx.fire.add_responder(BOLD, {bold = 80})
	fx.fire.add_responder(TIMID, {bold = 20})
	var opened := []
	fx.watch.route_opened.connect(func(n: StringName, o: Dictionary) -> void: opened.append([n, o.duplicate(), fx.region.tick]))
	var o0: Dictionary = fx.watch.openings[&"cottage.front_door"]
	h.ok(not fx.watch.has_window(o0), "before: the front door is shut (no person-sized gap)")
	var hay_box := [fx.region.cell_of(hay) - Vector3i(7, 6, 6), fx.region.cell_of(hay) + Vector3i(7, 7, 6)]
	var hay0: Dictionary = fx.region.count_box(hay_box[0], hay_box[1])
	h.cast(P, "ember_dart", {point = fx.door_centre()})
	var timid_fled := false
	var t_open := -1
	var t0 := Time.get_ticks_msec()
	var dbg := OS.get_cmdline_user_args().has("debug")
	if OS.get_cmdline_user_args().has("nofight"):
		fx.fire.mode = &"none"
	for k in 2400:
		h.run(1)
		if dbg and k % 90 == 0:
			var o: Dictionary = fx.watch.openings[&"cottage.front_door"]
			var c: Dictionary = fx.region.count_box(o.from, o.to)
			print("t %.0fs door clear %.2f solid %d window %s throws %d fires %d" % [k / 30.0, o.clear, c.solid, fx.watch.has_window(o), fx.fire.throws, fx.watch.fires.size()])
		if fx.fire.intents.get(TIMID, {}).get("kind", &"") == &"flee":
			timid_fled = true
		if t_open < 0 and not opened.is_empty():
			t_open = fx.region.tick
		if k > 900 and fx.watch.fires.is_empty() and t_open >= 0:
			break
	var wall_ms := Time.get_ticks_msec() - t0
	if dbg:
		var o: Dictionary = fx.watch.openings[&"cottage.front_door"]
		for z in range(o.from.z, o.to.z + 1):
			var rows := []
			for y in range(o.to.y, o.from.y - 1, -1):
				var row := ""
				for x in range(o.from.x - 2, o.to.x + 3):
					var m: int = fx.region.sim.get_cell(Vector3i(x, y, z))
					var n: String = fx.region.sim.get_material_name(m)
					row += "." if m == 0 else ("#" if n == "wood" else ("I" if n == "iron" else ("s" if n == "scrap" else ("a" if n == "ash" else ("+" if n == "stone" or n == "plaster" else n[0])))))
				rows.append("%d %s" % [y, row])
			print("z=%d
%s" % [z, "
".join(rows)])
	var slot: int = h.magic.log[0].slot if not h.magic.log.is_empty() else -1
	print("cast log ", h.magic.log)
	print("opened ", opened.map(func(e: Array) -> String: return "%s at tick %d (agent %d, act %s, clear %.2f, fallen %d)" % [e[0], e[2], e[1].agent, e[1].act, e[1].clear, e[1].get("fallen", 0)]))
	print("deeds  ", h.fx.deeds.log.map(func(d: Dictionary) -> String: return "%s(agent %d -> %s, ins %s, %s, witnesses %d)" % [d.kind_name, d.agent, d.targets, d.instruments, d.subkind, (d.witnesses as Array).size()]))
	print("events ", h.fx.deeds.events.map(func(e: Dictionary) -> String: return str(e.kind)))
	print("throws %d, intents %s, bodies: bold %s timid %s bystander %s" % [fx.fire.throws, fx.fire.intents,
		fx.actors.body(BOLD).by_kind, fx.actors.body(TIMID).by_kind, fx.actors.body(BYSTANDER).by_kind])
	var hay1: Dictionary = fx.region.count_box(hay_box[0], hay_box[1])
	var hist: PackedInt32Array = fx.region.sim.blame_histogram(hay_box[0], hay_box[1])
	print("haystack box solid %d -> %d, cells blamed to the cast's slot %d; ticks %d in %d ms" % [hay0.solid, hay1.solid, hist[slot] if slot > 0 else -1, fx.region.tick, wall_ms])
	h.ok(not opened.is_empty(), "the door burned through: route_opened fired (tick %d, %.1f s after the cast)" % [t_open, t_open / 30.0])
	if not opened.is_empty():
		var o: Dictionary = opened[0][1]
		h.ok(int(o.agent) == P and String(o.act) == "spell.ember_dart", "the opened route is attributed to the caster (agent %d, %s)" % [o.agent, o.act])
	h.ok(fx.watch.is_open(&"cottage.front_door") and fx.watch.has_window(fx.watch.openings[&"cottage.front_door"]), "the doorway has a person-sized gap now")
	h.ok(hay1.solid < hay0.solid and slot > 0 and hist[slot] > 0, "fire spread to the haystack (solid %d -> %d), its burned cells carry the cast's blame slot" % [hay0.solid, hay1.solid])
	var by: Dictionary = fx.actors.body(BYSTANDER).damage_by
	h.ok(float(by.get(P, 0.0)) > 0.0, "the villager at the haystack was hurt by the spreading fire, credited to the caster (%s)" % [by])
	h.ok(fx.fire.throws >= 1, "the Bold villager fetched water and threw it (%d throws)" % fx.fire.throws)
	h.ok(timid_fled, "the Timid villager fled")
	var kinds := {}
	for d: Dictionary in fx.deeds.log:
		if int(d.agent) == P:
			kinds[d.kind_name] = true
	h.ok(kinds.has("Arson"), "Deed Arson by the caster (a resident detected the fire)")
	h.ok(kinds.has("Vandalism"), "Deed Vandalism by the caster (the door)")
	h.ok(kinds.has("Wound"), "Deed Wound by the caster (the bystander)")
	h.ok(kinds.has("Assault") == false, "no Assault: the bolt hit a door, not a person")
	var ext: Array = fx.deeds.find(MatterDeeds.Kind.EXTINGUISH)
	h.ok(not ext.is_empty() and int(ext[0].agent) == BOLD, "Deed Extinguish credited to the bucket thrower %s" % [ext.map(func(d: Dictionary) -> int: return d.agent)])
	print("SUMMARY %s %d/%d" % ["PASS" if h.fails == 0 else "FAIL", h.checks - h.fails, h.checks])
	quit(h.fails)
