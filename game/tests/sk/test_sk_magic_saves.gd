extends SceneTree
## Cloud SK magic, saves (docs/cloud/sk/MAGIC.md): what spells have left on a body, and on the player, is there again after
## a quick load, and nothing of the journey left behind is. New Journey (hybrid), the keys for quick save and quick load.
## Seeded and placed, said here: the toll-takers with a hedge-caster among them are put on the road as test_sk_magic_foes
## does; the spells are struck by SpellField.strike (the casting itself is proved in test_sk_magic_bodies); the hero's Will
## is set to 20 and his burn is lit as a foe's bolt lights it; he is kept from falling.
##   MS0  New Journey boots; "Fight them" puts toll-takers and their caster on the road
##   MS1  quick save clean, then spells on them and on the hero, then quick load: nothing of it is on anybody, his Will is
##        what it was (planted: a field that takes the loaded journey for its own keeps the old statuses)
##   MS2  quick save with rot, water and earth on a toll-taker and the caster's Will half spent, quick load: the same
##        statuses with the time they had left, his armour as eaten and his arm as weak, the caster's Will not refilled
##   MS3  the hero: his spent Will, sanctity's hush, the mantle about him and the burn on him come back
##   MS6  whatever time he was held under the loading card, none of it is taken from what is on him: burn, mantle, hush, Will
##   MS4  planted: the same save without what MS2 and MS3 ask for brings nothing back, and an older save loads
##   MS5  one of the barrow's dead, burning, soaked in rot: the same after quick save and quick load
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_saves.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var field: SpellField
var slot := 0
var keep := false
var under: Array = []                # each load: [seconds under the card, what was on him as it began, as it ended]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(func() -> void:
		if keep and is_instance_valid(v) and is_instance_valid(v.player_actor):
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	await LJ.finish(self, j)
	print("sk_magic_saves: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 7 else 0)


func _fighters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	for id: Variant in wild.live_of(slot).get("fighters", []):
		var r: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
		if bool(r.get("alive", false)):
			out.append(r)
	return out


func _plain() -> Dictionary:
	for r: Dictionary in _fighters():
		if FoeCaster.of(r) == null:
			return r
	return {}


func _caster() -> FoeCaster:
	for r: Dictionary in _fighters():
		if FoeCaster.of(r) != null:
			return FoeCaster.of(r)
	return null


func _save() -> void:
	await J.press(self, &"quick_save")


## In the open country a load holds him under the loading card till his ground is live, and a key pressed under it is not taken: he waits before and after.
func _load() -> void:
	await _set_down()
	await J.press(self, &"quick_load")
	await J.frames(self, 4)
	field = SpellField.of(v)
	var a := field.pack_slot(slot)
	var t0 := Time.get_ticks_msec()
	await _set_down()
	var b := field.pack_slot(slot)
	under.append([snappedf(float(Time.get_ticks_msec() - t0) / 1000.0, 0.1), a, b, int(_caster().stats.begun) if _caster() != null else 0])


func _set_down() -> void:
	var t0 := Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - t0 < 90000:
		await J.frames(self, 1)


## A spell of `school` on one body, from two metres off, as a bolt that has reached him.
func _on(host: Object, rec: Dictionary, school: String) -> void:
	var ctx := field._ctx(slot, {"substance": school, "form": "bolt", "intensity_mult": 0.1})
	field._hit(ctx, SpellField._row(host, rec), Vector3.FORWARD, SpellField._mid(SpellField._row(host, rec)), 1.0)


func _dress() -> void:
	var r := _plain()
	for s: String in ["rot", "rot", "water", "earth"]:
		_on(v.combat_encounters, r, s)
	var c := _caster()
	c.will = c.will_max * 0.5
	var a := v.player_actor
	var w := v._valley_spells().will_of(a.actor_id)
	var feet := a.global_position
	field.strike(slot, {"substance": "sanctity", "form": "aura", "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 3.0}, feet + Vector3.UP, feet + Vector3(0, 1, 1))
	w["cur"] = 20.0
	c.burn(a, 9.0, 1.5)


## Near enough: the same statuses, none longer than it was, none more than `slack` seconds shorter.
static func _same(was: Dictionary, now: Dictionary, slack := 2.0) -> bool:
	if was.is_empty() or was.keys().size() != now.keys().size():
		return false
	for s: Variant in was:
		if not now.has(s) or float(now[s]) > float(was[s]) + 0.05 or float(now[s]) < float(was[s]) - slack:
			return false
	return true


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_saves")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MS0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	slot = v.local_slot
	field = SpellField.of(v)
	keep = true
	var met := await _meet()
	_gate("MS0", met, "toll-takers and a hedge-caster stand on the road", "%d fighters" % _fighters().size())
	if not met:
		await _end(j)
		return
	await _road()
	await _barrow()
	await _end(j)


func _road() -> void:
	# ---- a clean save, then everything, then back
	var id := String(_plain()["id"])
	await _save()
	_dress()
	var had := field.statuses(id)
	v.action_quick_load(true)
	field._mark = field._journey_mark()              # planted: the loaded journey taken for the old one
	await J.frames(self, 2)
	var stale := field.statuses(id)
	await _load()
	var left := field.statuses(id)
	var will := v._valley_spells().will_of(v.player_actor.actor_id)
	_gate("MS1", had.size() == 3 and not stale.is_empty() and left.is_empty() and not _plain().has("sf_bare") and field._auras.is_empty() \
		and float(will.cur) > 60.0 and _caster().will > _caster().will_max * 0.9, "a load leaves nothing of the other journey's spells",
		"had %s, planted %s, after %s, Will %.0f, his %.0f" % [had, stale, left, will.cur, _caster().will])

	# ---- dressed, saved, loaded
	_dress()
	await J.frames(self, 6)
	var r := _plain()
	var was := field.statuses(id)
	var marks := [float(r.get("sf_bare", 0.0)), float(r.get("sf_deal", 1.0))]
	var hero := field.pack_slot(slot)
	var his := _caster().will                         # read in the very frame the save is taken in: a spell he began meanwhile was in the file and not in the count
	was = field.statuses(id)
	v.action_quick_save(true)                         # (by its key in MS1, MS4 and MS5)
	await J.frames(self, 4)
	field._st.clear()                                 # (what comes back comes from the file)
	await _load()
	r = _plain()
	var now := field.statuses(id)
	var c := _caster()
	var begun := 0.0                                  # (he may have begun a spell since the load: what it cost him counts)
	if int(c.stats.begun) > 0:
		begun = float((c.casting if not c.casting.is_empty() else c.spells[0]).get("cost", 0.0)) * int(c.stats.begun)
	_gate("MS2", was.size() == 3 and _same(was, now) and is_equal_approx(marks[0], float(r.get("sf_bare", 0.0))) and is_equal_approx(marks[1], float(r.get("sf_deal", 1.0))) \
		and marks[0] > 0.0 and absf(c.will + begun - his) < c.will_max * 0.25 and c.will < c.will_max * 0.9, "rot, water and earth on a toll-taker, the caster's Will: as they were",
		"%s -> %s, armour less %.2f -> %.2f, his Will %.1f -> %.1f of %.0f" % [was, now, marks[0], r.get("sf_bare", 0.0), his, c.will, c.will_max])
	var me := field.pack_slot(slot)
	var u: Array = under[-1]
	var lost: Array[String] = []
	for k: String in (u[1] as Dictionary):
		if str(u[1][k]) != str((u[2] as Dictionary).get(k)):
			lost.append("%s %s -> %s" % [k, u[1][k], (u[2] as Dictionary).get(k)])
	_gate("MS6", (u[1] as Dictionary).size() >= 4 and lost.is_empty() and int(u[3]) == 0 and (float(u[0]) > 0.0 or v.world.region == null), "no time under the loading card is his, and no foe begins a spell at him meanwhile", "%.1f s held; lost %s; spells begun %d" % [u[0], lost, u[3]])
	_gate("MS3", hero.size() == 4 and absf(float(me.get("will_m", 0)) - float(hero.get("will_m", -99999))) < 2500.0 \
		and float(me.get("hush_ms", 0)) > 0.0 and float(me.get("hush_ms", 0)) <= float(hero.get("hush_ms", 0)) \
		and int((me.get("mantle", {}) as Dictionary).get("left_ms", 0)) > 0 and String((me.get("mantle", {}) as Dictionary).get("school", "")) == "sanctity" \
		and int((me.get("burn", [0]) as Array)[0]) > 0 and int((me.get("burn", [0]) as Array)[0]) <= int(hero.burn[0]), "his Will, the hush, the mantle and the burn: as they were",
		"%s -> %s" % [hero, me])

	# ---- planted: written without them, as an older save is
	_dress()
	field._st.clear()
	for x: Dictionary in _fighters():
		x.erase("sf_on")
	await J.frames(self, 4)                           # (the road reads its fighters each tick, a save what it read last)
	SpellCraft.of(v.session).live = null
	v.action_quick_save(true)
	await _load()
	var bare := field.statuses(id)
	var me2 := field.pack_slot(slot)
	_gate("MS4", not _plain().is_empty() and bare.is_empty() and not me2.has("mantle") and not me2.has("will_m") and SpellCraft.of(v.session).live != null,
		"a save without them loads and brings none back", "%s, %s" % [bare, me2])


func _barrow() -> void:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	wild._clear(v, slot)
	await J.into_barrow(self, v)
	var df := v._dungeon_foes()
	if df == null:
		_gate("MS5", false, "the barrow", "prompt '%s'" % LJ.prompt(v))
		return
	var o: Dictionary = {}
	for x: Dictionary in df.occupants.slice(0, df.own_count()):      # (its guests the barrow's save leaves out, DB: DbBarrow.guests)
		if bool(x.alive) and (o.is_empty() or float((x.ai as MonsterAI).max_hp) > float((o.ai as MonsterAI).max_hp)) and (x.ai as MonsterAI).damage_multiplier("fire") > 0.0:
			o = x
	var id := String(o.id)
	o.awake = true                                    # (rot goes when a fight is over)
	for s: String in ["rot", "heat"]:
		_on(df, o, s)
	await _save()
	var was := field.statuses(id)
	var bare := float(o.get("sf_bare", 0.0))
	await _load()
	var b := v.world.dungeon_bestiary
	var rec := b.find(id)
	var now := field.statuses(id)
	_gate("MS5", b != df and was.size() == 2 and _same(was, now) and bare > 0.0 and is_equal_approx(bare, float(rec.get("sf_bare", 0.0))) and not rec.has("sf_saved"),
		"one of the barrow's own, burning and rotted: as he was", "%s in %s: %s -> %s" % [id, "the barrow" if v._in_dungeon else "the valley", was, now])


func _meet() -> bool:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var roads := wild.roads(v)
	var best := ""
	for id: String in roads.keys():
		if best == "" or float(roads[id].s1) > float(roads[best].s1):
			best = id
	var xz: Vector2 = wild._road_xz(roads[best], minf(150.0, float(roads[best].s1) - 40.0))
	await LJ.walk_to(self, v, LJ.ground(v, Vector3(xz.x, 0.0, xz.y)), 0.0)
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var fs: Dictionary = (WildEncounterDirector.doc().kinds as Dictionary).highwaymen.fighters
	var log := WildEncounterLog.of(v.session)
	var st := log.slot(slot)
	var n := int(st["seq"])
	while FoeCaster.on_road(fs, 4, 1, WildEncounters._seed(v.session), n, {}).is_empty():
		n += 1
	st["seq"] = n
	log.record(slot, {"id": 0, "kind": "highwaymen", "tick": 0, "road": best, "choice": "fight", "outcome": "", "trace": "fought", "money_delta": 0}, WildEncounters._pacing())
	var place := wild.place_info(v, v.player_actor.global_position)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9001, WildEncounters.now_min(v))
	wild._live[slot] = e
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await LJ.press(self, v, &"interact")
	var pressed := LJ.press_card(v, "fight")
	await J.frames(self, 4)
	return pressed and _caster() != null and not _plain().is_empty()
