extends SceneTree
## Cloud SK: the places of magic among the 88 (docs/cloud/sk/PLACES_OF_MAGIC.md; game/magic/place_magic.gd), in the walked
## valley from New Journey. He is set down at each place at its hour; the place's own card and its own buttons do the rest.
## A place the valley of this seed has not is laid beside the road for the test (one help, said here).
##   PM1 stones   by day the act is shut; at dusk it takes all his Will, none comes before dawn, after dawn it does
##   PM2          a spell he cannot pay is paid by the stone, once that day; planted fault: the second is refused
##   PM3 altar    he bleeds, a foe's fall gives Will, his health stays under five sixths, sanctity is shut; a vigil ends it
##   PM4          broken, it takes no blood; the next day the thanks lie there, once
##   PM5 witch    one learned thing for another, the spell that needed it goes from his book, not again for seven days
##   PM6 ring     he who stirs pays; he who stands wakes at dawn and by night no witness names him (planted: by day one does)
##   PM7 tree     the men come; beaten, he bears the debt and the tree is empty
##   PM8          the blow that would fell him does not; planted fault: the next one does
##   PM9          a quick save and load keep every mark and what was done to each place
## Run: godot --headless --path game --script res://tests/sk/test_sk_places.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var c: SpellCraft
var pl: ValleyPlaces
var slot := 0
var laid := {}                     # place id -> the row the test laid


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_places")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("PM0", false, "New Journey boots the valley", String(j.get("error", "")))
	else:
		await _all()
	await LJ.finish(self, j)
	print("sk_places: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 9 else 0)


func _again() -> void:
	slot = v.local_slot
	c = ValleyMagicLife.craft(v)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)


## The place of a kind: the valley's own, else one laid by the road for the test. Its id.
func _place(poi: String) -> String:
	for p: Dictionary in pl.plan_list:
		if String(p["poi"]) == poi:
			return String(p["id"])
	var at := v.player_actor.global_position + Vector3(30.0 + 6.0 * pl.plan_list.size(), 0.0, 20.0)
	at.y = v.world.ground_y_at(at.x, at.z)
	laid["test_" + poi] = {"id": "test_" + poi, "poi": poi, "pos": at, "yaw": 0.0, "source": "native"}
	_lay()
	return "test_" + poi


## A new day plans the country anew: what the test laid is laid again.
func _lay() -> void:
	pl.ensure_plan(v)
	for id: String in laid:
		if pl.place_by_id(id).is_empty():
			pl.plan_list.append(laid[id])


func _hour(h: float) -> void:
	var now := ValleyPlaces.hour(v)
	ValleyOrientation.pass_minutes(v, posmod(int((h - now) * 60.0), 1440))
	await J.frames(self, 5)


## Opens the card of a place as its key does, and takes the row whose id is `row` ("" only opens). The rows' ids that can be taken.
func _open(id: String) -> Array:
	_lay()
	pl.open_card(v, "place", id, {})
	await J.frames(self, 2)
	return _rows(id).filter(func(r: Dictionary) -> bool: return bool(r["enabled"])).map(func(r: Dictionary) -> String: return String(r["id"]))


func _rows(id: String) -> Array:
	_lay()
	return pl._place_spec(v, id, {})["choices"]


func _shut() -> void:
	if pl._card != null and pl._card.is_open():
		pl._card.dismiss()
	await J.frames(self, 2)


func _will() -> Dictionary:
	return v._valley_spells().will_of(v.player_actor.actor_id)


func _all() -> void:
	await J.frames(self, 10)
	_again()
	var b := SkillBook.of(v.session)
	b.seed_slot(slot, {"levels": {"elements": 12, "mysteries": 12}})

	# ---- the stones
	var stones := _place("standing_stones")
	LJ.stand(v, pl.pos_of(v, stones))
	await _hour(12.0)
	var noon := await _open(stones)
	await _shut()
	await _hour(18.0)
	var dusk := await _open(stones)
	pl.choose(v, "pm:stone")
	await _shut()
	await J.frames(self, 400)
	var after := float(_will().cur)
	await _hour(6.2)
	await J.frames(self, 400)
	var morning := float(_will().cur)
	_gate("PM1", not ("pm:stone" in noon) and "pm:stone" in dusk and after <= 0.0 and morning > 0.0 and c.has_mark(slot, "stone"),
		"at dusk the stone takes all his Will; it comes back with the dawn", "noon %s, dusk %s, will %.1f then %.1f" % [noon, dusk, after, morning])
	var sp := v._valley_spells()
	var aid := v.player_actor.actor_id
	_will()["cur"] = -60.0
	var one: Dictionary = sp.charge_will(aid, String(sp.spell_of(slot).bolt))
	var had := float(_will().cur)
	_will()["cur"] = -60.0
	var two: Dictionary = sp.charge_will(aid, String(sp.spell_of(slot).bolt))
	_gate("PM2", String(one.why) == "" and had > 0.5 * float(_will().max) and String(two.why) != "", "a spell he cannot pay is paid by the stone; planted fault: the second that day is refused",
		"first '%s' leaves %.1f, second '%s'" % [one.why, had, two.why])
	_will()["cur"] = float(_will().max)

	# ---- the altar
	var altar := _place("sacrificial_altar")
	await _open(altar)
	pl.choose(v, "pm:bleed")
	await _shut()
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	await J.frames(self, 3)
	var top := v.player_actor.vitals.hp / v.player_actor.vitals.max_hp
	_will()["cur"] = 10.0
	PlaceMagic.on_hit(v, {"defeated": true, "target_kind": "bandit"})
	var fed := float(_will().cur)
	PlaceMagic.on_hit(v, {"defeated": true, "target_kind": "dummy"})
	var dummy := float(_will().cur)
	var deaf := sp._hand_refuses(slot, "sanctity")
	var shrine := _place("wayshrine")
	var at_shrine := await _open(shrine)
	pl.choose(v, "magic_vigil:pm:wash")
	await _shut()
	_gate("PM3", top < 0.84 and fed > 20.0 and is_equal_approx(dummy, fed) and deaf == "bowl" and "magic_vigil:pm:wash" in at_shrine and not c.has_mark(slot, "bowl") and sp._hand_refuses(slot, "sanctity") == "",
		"the bowl feeds him on a foe's fall, keeps a sixth of his health and shuts sanctity; a vigil ends it (planted: a dummy gives nothing)",
		"health %.2f, will 10 -> %.1f, dummy %.1f, '%s'" % [top, fed, dummy, deaf])
	await _open(altar)
	pl.choose(v, "pm:break")
	await _shut()
	var same_day := await _open(altar)
	await _shut()
	await _hour(fposmod(ValleyPlaces.hour(v) - 0.1, 24.0))
	await _hour(12.0)
	var next := await _open(altar)
	var coin := c.coin(slot)
	pl.choose(v, "pm:thanks")
	var got := c.coin(slot) - coin
	await _shut()
	var third := await _open(altar)
	await _shut()
	_gate("PM4", not ("pm:bleed" in same_day) and "pm:thanks" in next and got == 30 and not ("pm:thanks" in third), "broken it drinks no more; the thanks lie there a day later, once", "%s %s +%d %s" % [same_day, next, got, third])

	# ---- the witch
	var hut := _place("witch_hut")
	var none := await _open(hut)
	await _shut()
	c._st(slot)["schools"] = ["cold"]
	c._st(slot)["forms"] = ["cone"]
	c._table_slot = slot
	c.write(slot, "cold", "cone")
	c._table_slot = -1
	var wrote := c.bridge().spellbook_of(slot).size()
	await _open(hut)
	for ch: String in ["pm:trade", "pm:give:schools:cold", "pm:take:schools:sanctity"]:
		pl.choose(v, ch)
		await J.frames(self, 2)
	await _shut()
	var soon := await _open(hut)
	await _shut()
	_gate("PM5", not ("pm:trade" in none) and wrote == 1 and c.knows(slot, "schools", "sanctity") and not c.knows(slot, "schools", "cold") and c.bridge().spellbook_of(slot).is_empty()
		and not ("pm:trade" in soon), "she takes one learned thing and gives another; the spell that needed it is gone; not twice in a week",
		"learned %s, book %d -> %d" % [c.learned(slot), wrote, c.bridge().spellbook_of(slot).size()])

	# ---- the ring
	var fairy := _place("fairy_ring")
	LJ.stand(v, pl.pos_of(v, fairy))
	await _hour(23.0)
	coin = c.coin(slot)
	await _open(fairy)
	pl.choose(v, "pm:ring")
	await J.frames(self, 60)
	LJ.stand(v, pl.pos_of(v, fairy) + Vector3(2.0, 0.0, 0.0))
	await J.frames(self, 5)
	var fined := coin - c.coin(slot)
	var no_mark := not c.has_mark(slot, "shadow")
	await _open(fairy)
	pl.choose(v, "pm:ring")
	var n := 0
	while (not c.has_mark(slot, "shadow") or ValleyPassage.is_running(v)) and n < 4000:
		await process_frame
		n += 1
	await J.frames(self, 30)
	var woke := ValleyPlaces.hour(v)
	var by_day := PlaceMagic.unseen(v, c, slot)
	await _hour(12.0)
	by_day = PlaceMagic.unseen(v, c, slot)
	await _hour(23.0)
	var by_night := PlaceMagic.unseen(v, c, slot)
	_gate("PM6", fined > 0 and no_mark and c.has_mark(slot, "shadow") and woke >= 4.5 and woke < 7.0 and by_night and not by_day,
		"he who stirs pays, he who stands wakes at dawn and by night nobody can name him (planted: at noon they can)", "paid %d, woke %.1f, night %s, noon %s" % [fined, woke, by_night, by_day])

	# ---- the tree
	var tree := _place("hanging_tree")
	LJ.stand(v, pl.pos_of(v, tree))
	await J.frames(self, 30)
	await _open(tree)
	pl.choose(v, "pm:cut")
	await J.frames(self, 10)
	var ce := v.combat_encounters
	var foes: Array = (PlaceMagic.of(v).fight.get("foes", []) as Array).duplicate()
	var chase := foes.filter(func(f: String) -> bool: return bool((ce._targets_by_id[f] as Dictionary).get("aggro", false))).size()
	var early := c.has_mark(slot, "debt")
	_lay()
	for f: String in foes:
		(ce._targets_by_id[f] as Dictionary)["alive"] = false
	await J.frames(self, 5)
	var empty := await _open(tree)
	await _shut()
	_gate("PM7", foes.size() >= 2 and chase == foes.size() and not early and c.has_mark(slot, "debt") and not ("pm:cut" in empty) and bool(pl.body_state(tree, v)["marks"]["laid"]),
		"cut down, his hangmen come; beaten, the debt is his and the tree is empty", "%d men, %d after him" % [foes.size(), chase])

	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	var marks: Dictionary = (c._st(slot)["marks"] as Dictionary).duplicate(true)
	var done := {}
	for id: String in [stones, altar, tree]:
		done[id] = pl.store(v).place(id).duplicate()

	_fell()
	var lives := not v.player_actor.is_down() and v.player_actor.vitals.hp > 0.0 and not c.has_mark(slot, "debt")
	_fell()
	_gate("PM8", lives and v.player_actor.is_down(), "the blow that would fell him does not; planted fault: with the debt paid the next one does",
		"hp %.1f" % v.player_actor.vitals.hp)

	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	_again()
	_lay()
	var kept := true
	for m: String in ["stone", "debt", "shadow", "witch"]:
		kept = kept and c.mark(slot, m).hash() == SpellCraft._marks_kept(marks)[m].hash()
	for id: String in done:
		for k: String in ["broken", "thanked", "cut", "laid_until"]:
			kept = kept and pl.store(v).place(id).get(k, -1) == (done[id] as Dictionary).get(k, -1)
	_gate("PM9", kept and not v.player_actor.is_down(), "a quick save and load keep every mark and what was done to each place", "%s | %s" % [c._st(slot).get("marks", {}), done])


## A blow far beyond his health, by the game's own way in.
func _fell() -> void:
	var a := v.player_actor
	a.vitals.hp = 1.0
	a._fall({"attacker": null, "family": &"", "dtype": "cut", "zone": &"torso", "kind": &"swing"}, Vector3.FORWARD, 0)
