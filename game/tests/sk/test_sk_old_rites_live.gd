extends SceneTree
## Cloud SK, the old rites from New Journey (docs/cloud/sk/MAGIC_PLACES.md): the hybrid start (a sword and a staff), his own keys for the
## spell, the cast, the card, quick save and quick load. Set, said here: the clock is let run to the hour by ValleyOrientation; the pack
## that dens beside the stones lies low; Belorgard's valley has the stones only, so three of its other places wear the well, the ring and
## the ice shrine (as test_place_bodies_stand does), and he is set down 12 m from each and walks the rest.
##   OL0  New Journey; the stones' card tells what people say
##   OL1  Storm on the stones by day, and Tide at dusk, do nothing, and he is told why; Storm at dusk gives the Sigil for a third of
##        his health, once; the card says so ever after, and a light stands there
##   OL2  quick load to before it: he does not know the Sigil, the stones sleep, no light (planted by what OL1 left)
##   OL3  the well: Tide raises it; the coins taken: thirty coppers, an ill omen, no wish any more, and the other way is shut
##   OL4  the ring: shut by day; by night a day and a night go by and he has the Mantle
##   OL5  the ice shrine: Flame frees her; what she held is his; offering, prayer and vigil are over
##   OL6  quick save, quick load: all of it stands, body for body, and nothing can be done twice
##   OL7  no SCRIPT ERROR
## Run: godot --headless --path game --script res://tests/sk/test_sk_old_rites_live.gd   (some minutes)

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")
const WEAR: Array[String] = ["wishing_well", "fairy_ring", "ice_shrine"]

var checks := 0
var fails := 0
var least := 8                       # so many rows it has: fewer is a run that stopped
var v: LivingValley
var slot := 0
var worn := {}                       # place id -> the kind it wears
var trap: Variant = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_old_rites_live: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < least else 0)


func _pl() -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


func _until(hour: float) -> void:
	var at := posmod(roundi(hour * 60.0) - roundi(ValleyPlaces.hour(v) * 60.0), 1440)
	ValleyOrientation.pass_minutes(v, at)
	await J.frames(self, 20)
	_dress()                                 # a new day lays the valley's places anew


func _dress() -> void:
	var pl := _pl()
	pl.ensure_plan(v)
	if worn.is_empty():
		for r: Dictionary in pl.plan_list:
			if worn.size() < WEAR.size() and String(r["source"]) == "native":
				worn[String(r["id"])] = WEAR[worn.size()]
	for r: Dictionary in pl.plan_list:
		if worn.has(String(r["id"])):
			r["poi"] = worn[String(r["id"])]
	pl._stand_bodies(v, v.world)


func _id_of(kind: String) -> String:
	return String(worn.find_key(kind)) if kind != "standing_stones" else "wp:standing_stones"


## The body of a place stands, grown from what is known of it now.
func _up(id: String) -> bool:
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end:
		var b := _pl().bodies
		await J.frames(self, 6)
		if b.is_up(id) and not b._busy.has(id) and int(b._up[id]["sig"]) == PoiBodyStand._sig(b.spec_for(id)):
			return true
	return false


## To where one stands for a rite: set down 12 m before the place's front, the rest on foot.
func _to(id: String, hook: String) -> bool:
	var pl := _pl()
	if not pl.bodies.rows.has(id):
		return false
	var lie: Dictionary = pl.bodies.rows[id]["lie"]
	var mid: Vector2 = lie["mid"]
	var yaw := float(lie["yaw"])
	var from := mid + Vector2(sin(yaw), cos(yaw)) * 12.0
	LJ.stand(v, Vector3(from.x, 0.0, from.y))
	if not await _up(id):
		return false
	var hs := pl.bodies.hooks_of(id, hook)
	if hs.is_empty():
		return false
	await LJ.walk_to(self, v, hs[0]["pos"], 0.0)
	await J.frames(self, 6)
	return true


func _cast_at(id: String, rite: Dictionary, spell: String) -> bool:
	var thing := OldRites.thing_of(_pl(), id, rite)
	J.fill(v)
	if not await J.staff(self, v) or not await J.ready(self, v, spell):
		print("INFO no staff, or no spell named %s" % spell)
		return false
	OldRites.last = {}
	await J.look(self, v, thing + Vector3(0.0, 1.1, 0.0))
	var r := await J.cast(self, v)
	await create_timer(1.6).timeout
	await J.frames(self, 4)
	return bool(r.get("ok", false))


func _open_card(id: String) -> void:
	_pl().open_card(v, "place", id, {})      # the key's own path is Y's test (test_place_bodies_stand)
	await J.frames(self, 3)


func _shut_card() -> void:
	if _pl()._card != null and _pl()._card.is_open():
		LJ.press_card(v, "leave")
	await J.frames(self, 4)


func _row(id: String, choice: String) -> Dictionary:
	for c: Dictionary in _pl()._place_spec(v, id, {})["choices"]:
		if String(c["id"]) == choice:
			return c
	return {}


func _lights() -> int:
	return (v.get_meta(OldRites.HOME_LIGHT, {}) as Dictionary).size()


func _rite(kind: String, id: String) -> Dictionary:
	return OldRites._row(OldRites.kind(kind), id)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_old_rites")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("OL0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	trap = QP.new(self, "sk_old_rites").trap
	v.enable_autosave = false
	slot = v.local_slot
	var c := ValleyMagicLife.craft(v)
	var stones := "wp:standing_stones"
	await J.frames(self, 10)
	_dress()
	v.combat_encounters.set_wolves_lie_low(true)

	# the stones, at home
	var wake := _rite("standing_stones", "wake")
	var at: Vector3 = _pl().plan_row(stones)["pos"]
	var thing := OldRites.thing_of(_pl(), stones, wake)
	LJ.stand(v, at + Vector3(0.0, 0.0, -8.0))
	await J.frames(self, 30)
	await LJ.walk_to(self, v, at + Vector3(0.0, 0.0, 2.0), 0.0)
	await _until(12.0)
	var words := LJ.prompt(v)
	await J.press(self, &"interact")
	var said := v.get_tree().root.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).is_visible_in_tree() and (l as Label).text.contains(String(OldRites.kind("standing_stones")["said"]).left(40)))
	var facts: Array = _pl()._place_spec(v, stones, {})["facts"]
	var card_up := LJ.card_ids(v).has("ritual")
	_gate("OL0", card_up and String(facts[0]["v"]) == String(OldRites.kind("standing_stones")["said"]) and worn.size() == WEAR.size(), "the stones' card tells what people say", "prompt '%s', on the screen %s, wearing %s" % [words, said, worn])
	await _shut_card()
	await J.press(self, &"quick_save")
	await J.frames(self, 10)

	var t0 := _pl().toast_log.size()
	var noon := await _cast_at(stones, wake, "Storm")
	var why1 := String(OldRites.last.get("why", ""))
	await _until(18.2)
	var tide := await _cast_at(stones, wake, "Tide")
	var why2 := String(OldRites.last.get("why", ""))
	var told := _pl().toast_log.slice(t0)
	var knew := c.knows(slot, "forms", "rune")
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	var storm := await _cast_at(stones, wake, "Storm")
	var hp := v.player_actor.vitals.hp / v.player_actor.vitals.max_hp
	var done := OldRites.last.duplicate()
	var card := _pl()._card != null and _pl()._card.is_open()
	await _shut_card()
	await create_timer(3.0).timeout
	var again := await _cast_at(stones, wake, "Storm")
	var after := String(_pl()._place_spec(v, stones, {})["body"]).contains(String(wake["after"]))
	_gate("OL1", noon and why1 == "hours" and tide and why2 == "deaf" and told.size() == 2 and not knew and storm and bool(done.get("ok", false)) and c.knows(slot, "forms", "rune")
		and hp > 0.4 and hp < 0.75 and card and again and OldRites.last.is_empty() and after and _lights() == 1,
		"Storm at dusk wakes the stones, once, and nothing else does", "noon %s/%s tide %s/%s told %s; storm %s, health %.2f, card %s, again %s %s, after %s, lights %d, thing %s, here %s, '%s'" % [noon, why1, tide, why2, told, storm, hp, card, again, OldRites.last, after, _lights(), thing, v.player_actor.global_position, done.get("text", "")])

	await J.press(self, &"quick_load")
	await J.frames(self, 20)
	c = ValleyMagicLife.craft(v)
	_dress()
	v.combat_encounters.set_wolves_lie_low(true)
	await create_timer(3.0).timeout
	_gate("OL2", not c.knows(slot, "forms", "rune") and OldRites.done("standing_stones", _pl().store(v).place(stones)).is_empty() and _lights() == 0,
		"a load to before it: nothing of it is left", "knows %s, lights %d" % [c.knows(slot, "forms", "rune"), _lights()])
	await _until(18.2)
	LJ.stand(v, at + Vector3(0.0, 0.0, 2.0))
	await J.frames(self, 10)
	await _cast_at(stones, wake, "Storm")
	await _shut_card()

	# the well
	var well := _id_of("wishing_well")
	var raise := _rite("wishing_well", "raise")
	var there := await _to(well, "act:ritual")
	var none := _row(well, "rite:take").is_empty()
	var up := await _cast_at(well, raise, "Tide")
	var both := bool(_row(well, "rite:take").get("enabled", false)) and bool(_row(well, "rite:give").get("enabled", false))
	var coin := c.coin(slot)
	if not (_pl()._card != null and _pl()._card.is_open()):
		await _open_card(well)
	var took := LJ.press_card(v, "rite:take")
	await J.frames(self, 4)
	var got := c.coin(slot) - coin
	_gate("OL3", there and none and up and both and took and got == 30 and _pl().has_boon_kind(v, "omen") and not bool(_row(well, "ritual").get("enabled", true)) and _row(well, "rite:give").is_empty(),
		"the well is raised, its coins taken, and it grants no more", "there %s none %s up %s %s both %s took %s, %d coppers, wish %s" % [there, none, up, OldRites.last, both, took, got, _row(well, "ritual")])
	await _shut_card()

	# the ring
	var ring := _id_of("fairy_ring")
	var there2 := await _to(ring, "act:ritual")
	await _until(11.0)
	var by_day := _row(ring, "rite:dance")
	await _until(22.5)
	var day := ValleyPlaces.today(v)
	await _open_card(ring)
	var danced := LJ.press_card(v, "rite:dance")
	await J.frames(self, 20)
	_dress()
	_gate("OL4", there2 and not by_day.is_empty() and not bool(by_day["enabled"]) and danced and ValleyPlaces.today(v) == day + 1 and c.knows(slot, "forms", "aura") and _row(ring, "rite:dance").is_empty(),
		"a dance in the ring is a day and a night, and the Mantle", "there %s by day %s danced %s days %d hour %.1f '%s'" % [there2, by_day.get("enabled"), danced, ValleyPlaces.today(v) - day, ValleyPlaces.hour(v), OldRites.last.get("text", "")])
	await _shut_card()

	# the ice shrine
	var ice := _id_of("ice_shrine")
	await _until(10.0)
	var there3 := await _to(ice, "act:offer")
	var flame := await _cast_at(ice, _rite("ice_shrine", "free"), "Flame")
	var freed := OldRites.last.duplicate()
	var over := ["offer", "pray"].all(func(x: String) -> bool: return not bool(_row(ice, x).get("enabled", true)))
	var held := _held("tomb_amulet")
	_gate("OL5", there3 and flame and String(freed.get("rite", "")) == "free" and over and _row(ice, "rite:watch").is_empty() and held == 1,
		"Flame frees her, and there is nobody there to pray to", "there %s flame %s %s over %s holds %d" % [there3, flame, freed, over, held])
	await _shut_card()

	# kept
	var was := {}
	for id: String in [well, ring, ice]:
		was[id] = OldRites.done(worn[id], _pl().store(v).place(id))
	await _up(ice)
	var body := String(_pl().bodies.made_of(ice).get("vdigest", ""))
	await J.press(self, &"quick_save")
	await J.frames(self, 10)
	await J.press(self, &"quick_load")
	await J.frames(self, 20)
	c = ValleyMagicLife.craft(v)
	_dress()
	await create_timer(3.0).timeout
	var kept := was.keys().all(func(id: String) -> bool: return OldRites.done(worn[id], _pl().store(v).place(id)) == was[id] and not (was[id] as Array).is_empty())
	var stands := await _up(ice)
	var same := String(_pl().bodies.made_of(ice).get("vdigest", "-")) == body
	_gate("OL6", kept and stands and same and c.knows(slot, "forms", "rune") and c.knows(slot, "forms", "aura") and _lights() == 1 and _row(ring, "rite:dance").is_empty() and not bool(_row(well, "ritual").get("enabled", true)),
		"all of it stands after quick save and quick load", "kept %s %s, body up %s same %s, lights %d" % [kept, was, stands, same, _lights()])
	_gate("OL7", trap == null or int(trap.count) == 0, "no SCRIPT ERROR", "" if trap == null else str(trap.lines.slice(0, 4)))
	await _end(j)


func _held(good: String) -> int:
	var goods: Dictionary = ValleyEconomyBinding.of(v).ledger().slot_state(slot)["commodities"]
	return int((goods.get(good + "|fresh|common", {}) as Dictionary).get("count", 0))
