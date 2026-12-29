extends "res://scenes/valley/dg/tests/test_dg_ways_ground_e2e.gd"
## Lane DG ways: what can be dug at an old place is dug with his own spade, from New Journey, blow by blow by key. Where the valley's
## plan has no place of the kind, one of its own places wears it through the stand's own call (ValleyPlaces._stand_bodies), and
## that is written.
##   PD1  a field or a fort: bare ground, his strokes, and at the depth of an arm a thing is in his pack and coin in his purse
##   PD2  fault held: it pays once, to neither player again
##   PD3  a grave: a stray stroke is refused; by the card he means it; then it is Desecrate, the curse, and the find; its own card has
##        nothing left to give
##   PD4  F5, F9 and a week: opened as he left it, nothing pays again, and the body stands where it stood (fault: on the dug
##        ground it would sink)
##   PD5  laid back by the card: the find and the coin gone, the earth whole, the talk ended
##   PD6  zero script errors
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_places_e2e.gd

const HONEST: Array[String] = ["battlefield", "hillfort", "ruined_tower"]
const GRAVES: Array[String] = ["kurgan", "giant_grave", "plague_pit", "bog_body_site"]

var wear := {}                       # place id -> kind


func vp() -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


## The plan is made anew every morning and after a load: what a place wears is put on again.
func dressed() -> void:
	vp().ensure_plan(v)
	var on := false
	for r: Dictionary in vp().plan_list:
		var id := String(r["id"])
		if wear.has(id) and String(r["poi"]) != String(wear[id]):
			r["poi"] = wear[id]
			on = true
	if on:
		vp()._stand_bodies(v, v.world)


func up(id: String) -> bool:
	for i in 1800:
		if i % 30 == 0:
			dressed()
		if vp().bodies.is_up(id) and not vp().bodies._busy.has(id):
			return true
		await frames(1)
	return false


func rec(id: String) -> Dictionary:
	return EarthWays.Places.rec(v, id)


func dig_spot(id: String) -> Vector3:
	var hs := vp().bodies.hooks_of(id, "dig")
	if hs.is_empty():
		return Vector3.INF
	var p: Vector3 = hs[0]["pos"]
	return Vector3(p.x, EarthWaysEarth.base_y(v, p.x, p.z), p.z)


## Would the ground at the hook give under a spade (ValleyEarth's own answer without the grave's guard)?
func gives(at: Vector3) -> String:
	var e := ValleyEarth.of(v)
	var had: Dictionary = e.guards.duplicate()
	e.guards.erase(&"earth_ways_places")
	var why := ""
	var c := EarthWaysEarth.cell_of(at)
	for k in 12:
		var x := c.x - k % 2
		var z := c.z - (k / 2) % 2
		var q := Vector3i(x, e.ledger.top(x, z) - 1 - k / 4, z)
		var may := e.may_dig(slot, q)
		if not bool(may["ok"]):
			why = String(may["key"])
		elif StringName(may["deed"]) != &"":
			why = "another's ground"
		elif not EarthStrata.is_loose(e.material(q)):
			why = "rock"
	e.guards = had
	return why


## A place of one of `kinds` whose bare ground gives: one the plan has, else one of its places that wears it. "" none.
func find_place(kinds: Array[String], not_id := "") -> String:
	var tries: Array = []
	for p: Dictionary in vp().plan_list:
		if String(p["poi"]) in kinds and not bool(p.get("anchor", false)):
			tries.append([String(p["id"]), String(p["poi"])])
	for kind in kinds:
		for p: Dictionary in vp().plan_list:
			if not String(p["poi"]).contains(":") and not bool(p.get("anchor", false)) and not String(p["poi"]) in kinds:
				tries.append([String(p["id"]), kind])
	for t: Array in tries.slice(0, 24):
		if String(t[0]) == not_id:
			continue
		var was := String(vp().plan_row(t[0])["poi"])
		if was != String(t[1]):
			wear[t[0]] = t[1]
			dressed()
		var at: Vector3 = vp().plan_row(t[0])["pos"]
		await close_all()
		v.world.teleport_player(v.player_actor, at + Vector3(0.0, 0.4, 0.0))
		await frames(30)
		var why := "it did not grow" if not await up(t[0]) else ""
		if why == "":
			await frames(60)
			why = gives(dig_spot(t[0])) if dig_spot(t[0]).is_finite() else "no bare ground"
		print("  %s at %s: %s%s" % [t[1], t[0], "the plan's own" if was == String(t[1]) else "worn by the place of the " + was, "" if why == "" else "; not here: " + why])
		if why == "":
			return t[0]
		if wear.erase(t[0]):
			vp().plan_row(t[0])["poi"] = was
			vp()._stand_bodies(v, v.world)
	return ""


## The way's own card at `at`, by E; its choices {id: open}.
func ask(at: Vector3) -> Dictionary:
	for i in 6:
		await close_all()
		await go(at + Vector3.FORWARD.rotated(Vector3.UP, i * 1.1) * 0.9, 0.5)
		look_at(at)
		await frames(3)
		await key(KEY_E)
		await frames(3)
		var ids := LJ.card_ids(v)
		if String(ways()._card_part) == "places" and not ids.is_empty():
			var out := {}
			var card: Control = v.hud_orchestrator.interaction_card
			for k in 12:
				var b: Button = card.call(&"choice_button_at", k) as Button
				if b != null and card.call(&"is_open"):
					out[String(b.get_meta(&"choice_id", ""))] = not b.disabled
			return out
	return {}


func pack() -> int:
	return EarthWays.ledger(v).list_items(slot).size()


func item(id: String) -> ItemModel:
	return EarthWays.ledger(v).get_item(slot, int(rec(id).get("item", 0)))


func _run() -> void:
	print("== lane DG: the old places' ground, for his own spade ==")
	var j: Dictionary = await LJ.begin(self, "dg_places")
	v = j.get("v")
	launcher = j.get("launcher")
	_ok("BOOT", "New Journey reaches the walked valley", bool(j.get("ok", false)) and ways() != null and EarthWaysEarth.node(v) != null, String(j.get("error", "")))
	if v == null:
		await _finish()
		quit(_failed)
		return
	v.enable_autosave = false
	slot = v.local_slot
	await frames(30)
	await close_all()
	await wait_until(9, 14)
	EarthWays.give_thing(v, slot, "spade")                 # setup: he has bought one
	vp().ensure_plan(v)

	# ---- PD1
	var a := await find_place(HONEST)
	_ok("PD1", "a field or a fort stands in the walked valley, with ground that gives", a != "")
	if a != "":
		var at := dig_spot(a)
		var n0 := pack()
		var c0 := purse()
		var ask1 := await ask(at)
		await close_all()
		var blows := await _dig_by_hand(at, 0.74, 160)
		await frames(60)
		var it := item(a)
		_ok("PD1", "his own strokes bring it up: into the pack, and coin into the purse", it != null and pack() == n0 + 1 and purse() == c0 + int(rec(a).get("cp", -1)) and purse() > c0 and String(rec(a).get("s", "")) == "taken",
			"%d blows, %.2f m deep; card %s; %s, %d coppers: %s" % [blows, EarthWaysEarth.dug_depth(v, at.x, at.z), ask1, it.display_name if it != null else "nothing", purse() - c0, ways().last_line])
		_ok("PD1", "it says where it was dug and how long it had lain there, and nobody knows its maker", it != null and it.maker_name == "unknown" and " ".join(ItemCard.story(it, slot)).contains("It had lain there some"), " ".join(ItemCard.story(it, slot)) if it != null else "")
		# ---- PD2
		var c1 := purse()
		_dig_box(at, 0.6, 1.25)
		await frames(60)
		_ok("PD2", "FAULT held: dug deeper it pays no more, and the other player gets nothing", purse() == c1 and pack() == n0 + 1 and ways().places.bring_up(v, slot, a) == "" and ways().places.bring_up(v, 1 - slot, a) == "", str(rec(a)))

	# ---- PD3
	var g := await find_place(GRAVES, a)
	_ok("PD3", "a grave stands in the walked valley, with ground that gives", g != "")
	if g != "":
		var at2 := dig_spot(g)
		var c := EarthWaysEarth.cell_of(at2 + Vector3(0.0, -0.1, 0.0))
		await frames(60)
		var stray := EarthWaysEarth.dig(v, slot, [c] as Array[Vector3i], &"spade")
		_ok("PD3", "FAULT held: a stray stroke opens no grave", int(stray.get("dug", 1)) == 0 and String(stray.get("reason", "")) == EarthWays.word("mound_guard"), str(stray))
		var r := await ask(at2)
		_ok("PD3", "the card asks whether he means it", r.get("mean", false), "%s '%s'" % [r, card_title()])
		await press("mean")
		var n1 := pack()
		var c2 := purse()
		var d0: int = v.session.deeds.log.size()
		var floor0 := (vp().bodies.node_of(g)).global_position.y
		await _dig_by_hand(at2, 0.74, 160)
		await frames(60)
		var of_grave: Array = v.session.deeds.log.slice(d0).filter(func(d: Dictionary) -> bool: return String(d.kind) == "Desecrate")
		var it2 := item(g)
		_ok("PD3", "it is a crime, once, and it gives what lay there", of_grave.size() == 1 and it2 != null and pack() == n1 + 1 and purse() > c2 and String((st().of_slot(slot).get("curse", {}) as Dictionary).get("id", "")) == "place:" + g,
			"%s, %d coppers; %d deeds, witnesses %s: %s" % [it2.display_name if it2 != null else "nothing", purse() - c2, of_grave.size(), str((of_grave[0].witnesses as Array).size()) if not of_grave.is_empty() else "-", ways().last_line])
		var has_rob: bool = (vp().wp.choices_of(String(vp().plan_row(g)["poi"]), []) as Array).any(func(q: Dictionary) -> bool: return String(q["id"]) in ["rob", "search"])
		var again: Dictionary = vp()._place_choice(v, g, "rob" if vp().wp.choices_of(String(vp().plan_row(g)["poi"]), []).any(func(q: Dictionary) -> bool: return String(q["id"]) == "rob") else "search")
		_ok("PD3", "its own card has nothing left to give", has_rob and not bool(again.get("ok", false)), str(again).left(160))

		# ---- PD4
		var kept := JSON.stringify(st().shared["places"])
		await save_load()
		dressed()
		var ok4 := await up(g)
		_ok("PD4", "after F5 and F9 it is as he left it", JSON.stringify(st().shared.get("places", {})) == kept and ok4 and EarthWaysEarth.dug_depth(v, at2.x, at2.z) >= 0.74 and item(g) != null, "%s, %.2f m" % [str(st().shared.get("places", {})).left(200), EarthWaysEarth.dug_depth(v, at2.x, at2.z)])
		var c3 := purse()
		var n3 := pack()
		for _d in 7:
			ValleyLawLife.pass_minutes(v, 1440)
			dressed()
			await frames(30)
		await close_all()
		await wait_until(9, 14)
		dressed()
		await up(g)
		_dig_box(at2, 0.5, 1.0)
		await frames(60)
		var here := dig_spot(g)
		_ok("PD4", "a week on nothing has come back to be dug", purse() <= c3 and pack() == n3 and String(rec(g).get("s", "")) == "taken", "%d to %d" % [c3, purse()])
		var mid: Vector2 = vp().bodies.rows[g]["lie"]["mid"]
		var y_dug := v.world.ground_y_at(at2.x, at2.z)
		_ok("PD4", "its body stands where it stood, the hole beside it", vp().bodies.is_up(g) and absf(vp().bodies.node_of(g).global_position.y - floor0) < 0.02 and here.distance_to(at2) < 0.05
			and is_equal_approx(vp().bodies._y(at2.x, at2.z), v.world.natural_y_at(at2.x, at2.z)), "floor %.2f, was %.2f, at %s" % [vp().bodies.node_of(g).global_position.y, floor0, mid])
		_ok("PD4", "FAULT held: asked of the dug ground it would lie lower", y_dug < v.world.natural_y_at(at2.x, at2.z) - 0.7, "%.2f under %.2f" % [y_dug, v.world.natural_y_at(at2.x, at2.z)])

		# ---- PD5
		var cp := int(rec(g).get("cp", 0))
		var c4 := purse()
		var n4 := pack()
		if purse() < cp:
			EarthWays.pay(v, slot, cp)
			c4 = purse()
		var r5 := await ask(at2)
		await press("mend")
		await settle_ground()
		await frames(90)
		_ok("PD5", "laid back: the find and the coin gone, the earth whole, the talk ended", r5.get("mend", false) and purse() == c4 - cp and pack() == n4 - 1 and EarthWaysEarth.dug_depth(v, at2.x, at2.z) < 0.01
			and (st().of_slot(slot).get("curse", {}) as Dictionary).is_empty() and String(rec(g).get("s", "")) == "mended", "%s; %d to %d, pack %d to %d, %.2f m; %s" % [r5, c4, purse(), n4, pack(), EarthWaysEarth.dug_depth(v, at2.x, at2.z), ways().last_line])
		await frames(40)
		var shut := EarthWaysEarth.dig(v, slot, [c] as Array[Vector3i], &"spade")
		_ok("PD5", "and it is shut again", int(shut.get("dug", 1)) == 0)
	_ok("PD6", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	await _finish()
	quit(_failed)
