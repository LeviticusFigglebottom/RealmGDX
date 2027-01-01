extends SceneTree
## Cloud SK magic, part bodies (docs/cloud/sk/MAGIC.md), lived from New Journey (sk_magic_journey.gd): spells written by
## the cards of the writing table, readied by the spell key, cast by the cast key at the yard's posts, at the crag's
## bandits and at the barrow's dead. Every effect with and without its rule is in test_sk_magic_bodies_keys.gd.
## Seeded, to save hours: elements and mysteries at level 12, the purse at 400, every school and shape known (learning is
## proved in test_sk_magic_core / _places), the hour set to ten in the forenoon for the drill-master. The hero is stood near the foe he goes for; before a cast his Will is filled,
## and at the crag his health is kept up, so that the test and not the bandits decides when it ends. The two bandits who
## are not the archer are put down by the encounters' own damage path before MB6, the archer after it.
##   MB0  New Journey boots; six spells are written by the cards
##   MB1  a written Flame Fan strikes all three posts of the yard at once and they burn on; in third and in first person
##   MB2  Ser Aldric, outside a spar, stands untouched in the same fan
##   MB3  Tide then Frost at a bandit of the crag: soaked, then frozen fast; without the soaking only chilled
##   MB4  Rot: the bandit's armour is eaten and his arm weak, the caster has paid with his own health
##   MB5  a Flame Sigil on open ground goes off under the bandit who comes at him, not under his own feet
##   MB6  a Stone Wall stops the marksman's arrows, which hurt him when it is gone
##   MB7  quick save and quick load with a sigil and a wall standing: both stand where they stood, are drawn, and run on
##   MB8  the hand that used rot today: Sanctity is refused, its Will is not paid
##   MB10 five casts of Flame in the yard and five in the barrow take the same Will
##   MB9  in the barrow, a hand clean again: Sanctity strikes one of the dead far harder than Flame, and it does not rise
## Planted faults: SK_MAGIC_FAULT=<paths under "bodies" in data/magic/walked.json, comma between> takes those rules out:
## statuses.burning fails MB1, schools.rot.bite_hp MB4, shapes.rune MB5, turns.solid MB6, schools.sanctity.hurt_dead MB9.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_bodies.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const BOOK := [["heat", "cone"], ["cold", "cone"], ["rot", "bolt"], ["heat", "rune"], ["earth", "ward"], ["sanctity", "touch"]]

var checks := 0
var fails := 0
var v: LivingValley
var keep_well := false
var five_up: Array = []


## What five casts of one spell ask of his Will, one after another from a full bar: what each took as it left the hand.
func _five(spell: String, at: Variant) -> Array:
	await J.ready(self, v, spell)
	_fill()
	var took: Array = []
	var will := v._valley_spells().will_of(v.player_actor.actor_id)
	for _i in 5:
		await J.look(self, v, at.call() if at is Callable else at)
		var had := [float(will.cur)]
		var see := func(_s: int, r: Dictionary) -> void: took.append(snappedf(float(had[0]) - float(r.get("will", had[0])), 0.1) if bool(r.get("ok", false)) else -1.0)
		var note := func() -> void: had[0] = float(will.cur)
		process_frame.connect(note)
		v._valley_spells().cast_submitted.connect(see)
		await J.cast(self, v)
		v._valley_spells().cast_submitted.disconnect(see)
		process_frame.disconnect(note)
	_fill()
	return took


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(_keep)
	_run.call_deferred()


func _keep() -> void:
	if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor):
		v.player_actor.vitals.hp = maxf(v.player_actor.vitals.hp, v.player_actor.vitals.max_hp * 0.7)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep_well = false
	await LJ.finish(self, j)
	print("sk_magic_bodies: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 11 else 0)


func _rec(id: String) -> Dictionary:
	return v.combat_encounters._targets_by_id.get(id, {})


func _fill() -> void:
	var w := v._valley_spells().will_of(v.player_actor.actor_id)
	w["cur"] = w["max"]


## Readies the spell by its name, looks, and presses the cast key. `at`: a place, or a Callable that says where now.
func _cast(spell: String, at: Variant) -> Dictionary:
	if not await J.ready(self, v, spell):
		return {"why": "not in his book: " + spell}
	for _try in 3:                               # (a blow he reels from swallows the key: he presses it again)
		_fill()
		await J.look(self, v, at.call() if at is Callable else at)
		var r := await J.cast(self, v, 6000)
		if not r.is_empty():
			return r
	return {}


func _until(fn: Callable, s: float) -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(fn.call()):
			return true
		await process_frame
	return bool(fn.call())


func _chest(id: String) -> Callable:
	return func() -> Vector3: return (_rec(id).pos as Vector3) + Vector3(0.0, 1.0, 0.0)


## Stands `metres` from a body, on the side he is on.
func _by(id: String, metres: float) -> void:
	var p: Vector3 = _rec(id).pos
	var d := v.player_actor.global_position - p
	d.y = 0.0
	LJ.stand(v, p + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * metres, p)
	await physics_frame
	await J.frames(self, 2)


func _write(rows: Array) -> void:
	for w: Array in rows:
		if ValleyMagicLife.of(v).card() == null:
			await J.open_place(self, v, "table")
		await J.click(self, v, "write")
		await J.click(self, v, "school:" + String(w[0]))
		await J.click(self, v, "form:" + String(w[1]))
		await J.frames(self, 2)
	ValleyMagicLife.of(v).close_card()


func _yard(field: SpellField) -> void:
	var hero := v.player_actor
	var posts := ["dummy_timber", "dummy_mail", "dummy_plate"]
	var mid: Vector3 = _rec("dummy_mail").pos
	var yard := {}
	for view: StringName in [&"tp", &"fp"]:
		if v.player_ctrl.view != view:
			await J.press(self, &"toggle_view")
			await J.frames(self, 20)
		await LJ.walk_to(self, v, mid + Vector3(0.0, 0.0, 3.8), 0.0)
		var lit: Array = [0]
		var see_lit := func() -> void: lit[0] = maxi(lit[0], posts.filter(func(id: String) -> bool: return field.has_status(id, "burning")).size())
		process_frame.connect(see_lit)
		var had: Array = posts.map(func(id: String) -> int: return int(_rec(id).hits_taken))
		var r := await _cast("Flame Fan", mid + Vector3(0.0, 1.0, 0.0))
		var struck := (field.last.get("hits", []) as Array).duplicate()
		await _until(func() -> bool: return posts.all(func(id: String) -> bool: return field.statuses(id).is_empty()), 15.0)
		process_frame.disconnect(see_lit)
		var on: Array = posts.map(func(id: String) -> int: return int(_rec(id).hits_taken) - int(had[posts.find(id)]) - 1)
		yard[view] = {"ok": bool(r.get("ok", false)), "struck": struck, "lit": lit[0], "burns": on}
	var good := func(y: Dictionary) -> bool: return bool(y.ok) and (y.struck as Array).size() == 3 and int(y.lit) == 3 and int((y.burns as Array).min()) >= 5
	_gate("MB1", good.call(yard[&"tp"]) and good.call(yard[&"fp"]), "a written fan strikes all three posts and they burn on, in both views", str(yard))
	await J.press(self, &"toggle_view")
	await J.frames(self, 20)
	five_up = await _five("Flame", mid + Vector3(0.0, 1.0, 0.0))

	var ald := _rec("duelist_ser_aldric")
	var ap: Vector3 = ald.pos
	await LJ.walk_to(self, v, ap, 2.4)
	var side := (ap - hero.global_position).cross(Vector3.UP).normalized()
	var hp0 := float(ald.hp)
	var r2 := await _cast("Flame Fan", ap + side * 1.3 + Vector3(0.0, 0.6, 0.0))
	var off := SpellField._flat(ald.pos, hero.global_position)
	_gate("MB2", bool(ald.get("present", true)) and bool(r2.get("ok", false)) and off < 4.0 and float(ald.hp) == hp0 and not bool(ald.spar_active)
		and not (field.last.hits as Array).has("duelist_ser_aldric"), "the drill-master stands untouched at the edge of the fan",
		"there %s, hp %.0f, %.1f m off, struck %s" % [ald.get("present", true), ald.hp, off, field.last.hits])
	print("INFO yard: middle post %s, Aldric %s" % [mid, ap])


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_bodies")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MB0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	for path: String in OS.get_environment("SK_MAGIC_FAULT").split(",", false):
		var d := SpellField.rules()
		var parts := path.split(".")
		for i in parts.size() - 1:
			d = d.get(parts[i], {})
		print("planted fault: %s taken out (%s)" % [path, d.erase(parts[parts.size() - 1])])
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	var field := SpellField.of(v)
	var hero := v.player_actor
	SkillBook.of(v.session).seed_slot(slot, {"levels": {"elements": 12, "mysteries": 12}})
	v.session.surfaces.credit_coin(slot, 400 - c.coin(slot))
	v.session.purse.reconcile(slot)
	(c._st(slot)["schools"] as Array).append_array(["cold", "earth", "rot", "sanctity"])
	(c._st(slot)["forms"] as Array).append_array(["cone", "ward", "rune", "wave", "aura"])
	await _write(BOOK.slice(0, 1))               # the first alone: the drill-master goes home while the rest is written
	var staffed := await J.staff(self, v)
	v.ai_director.set_hour(10.0)                 # the drill-master is on his post in the forenoon
	await J.frames(self, 20)
	await _yard(field)
	await _write(BOOK.slice(1))
	staffed = await J.staff(self, v) and staffed
	var names: Array = c.bridge().spellbook_of(slot).map(func(r: Dictionary) -> String: return ValleyMagicLife.spell_name(r))
	_gate("MB0", names.size() == 6 and staffed, "six spells written by the cards, the staff in hand", "book %s, said '%s'" % [names, ValleyMagicLife.of(v).last_line])
	if names.size() < 6 or not staffed:
		await _end(j)
		return

	# ---- the crag
	keep_well = true
	var cleaver := _rec("bandit_cleaver")
	var skir := _rec("bandit_skirmisher")
	var bow := _rec("bandit_marksman")
	print("INFO places: crag %s %s %s, magic %s" % [cleaver.pos, skir.pos, bow.pos, ValleyMagicLife.of(v).places(v)])
	var froze: Array = [false, false]
	var see := func() -> void:
		froze[0] = froze[0] or field.has_status("bandit_cleaver", "frozen")
		froze[1] = froze[1] or field.has_status("bandit_cleaver", "chilled")
	process_frame.connect(see)
	await _by("bandit_cleaver", 3.0)
	await _cast("Frost Fan", _chest("bandit_cleaver"))
	var dry := froze.duplicate()
	await _until(func() -> bool: return field.statuses("bandit_cleaver").is_empty(), 20.0)
	var soaked := false
	for _try in 5:                               # he moves, and a jet can miss him
		await _by("bandit_cleaver", 5.0)
		await J.ready(self, v, "Tide")
		froze[0] = false
		await _cast("Tide", _chest("bandit_cleaver"))
		soaked = await _until(func() -> bool: return field.has_status("bandit_cleaver", "wet"), 2.0)
		if not soaked:
			continue
		await J.ready(self, v, "Frost Fan")
		await _by("bandit_cleaver", 2.6)
		await _cast("Frost Fan", _chest("bandit_cleaver"))
		if bool(froze[0]):
			break
	process_frame.disconnect(see)
	_gate("MB3", dry == [false, true] and soaked and bool(froze[0]), "soaked and then frozen fast; only chilled when dry",
		"dry [frozen, chilled] %s, soaked %s, then frozen %s" % [dry, soaked, froze[0]])

	var rot := {}
	var paid := 0.0
	var took: Array = [0.0]
	var hear := func(ev: Dictionary) -> void: took[0] = float(took[0]) + float(ev.get("damage_applied", 0.0))
	v.combat_encounters.enemy_attack_resolved.connect(hear)
	for _try in 3:
		await _by("bandit_cleaver", 6.0)
		await J.ready(self, v, "Rot Dart")
		keep_well = false
		hero.vitals.hp = hero.vitals.max_hp
		took[0] = 0.0
		rot = await _cast("Rot Dart", _chest("bandit_cleaver"))
		paid = hero.vitals.max_hp - hero.vitals.hp - float(took[0])
		keep_well = true
		if await _until(func() -> bool: return field.has_status("bandit_cleaver", "rotted"), 1.5):
			break
	v.combat_encounters.enemy_attack_resolved.disconnect(hear)
	_gate("MB4", field.has_status("bandit_cleaver", "rotted") and float(cleaver.get("sf_bare", 0.0)) > 0.0 and float(cleaver.get("sf_deal", 1.0)) < 1.0
		and paid > 4.0, "rot eats the bandit's armour and his arm and bites the caster",
		"cast %s, armour %.2f less %.2f, arm x%.2f, he paid %.1f hp (blows took %.1f)" % [rot.get("ok", rot.get("why")), cleaver.armor_dr, cleaver.get("sf_bare", 0.0), cleaver.get("sf_deal", 1.0), paid, took[0]])

	# ---- a sigil on the way between them
	await _by("bandit_skirmisher", 9.0)
	var br := c.bridge()
	var sprung_by: Array = [[]]
	var sig := await _cast("Flame Sigil", func() -> Vector3: return hero.global_position + ((skir.pos as Vector3) - hero.global_position).normalized() * 2.0)
	var runes_on := br._runes.keys()
	var spot := Vector3.INF
	if not runes_on.is_empty():
		var lp: Array = br._runes[runes_on[-1]].local_pos
		spot = Vector3(lp[0], lp[1], lp[2])
	var minded := false
	if spot != Vector3.INF and not br.standing("rune").is_empty():
		LJ.stand(v, spot, skir.pos)                # over it himself first: it does not mind him
		await J.frames(self, 8)
		minded = br.standing("rune").is_empty() and (field.last.hits as Array).is_empty()
	var sprung := false
	var end_t := Time.get_ticks_msec() + 30000
	while spot != Vector3.INF and not sprung and Time.get_ticks_msec() < end_t:
		sprung = br.standing("rune").is_empty()
		var back := spot - (skir.pos as Vector3)
		back.y = 0.0
		LJ.stand(v, spot + back.normalized() * 1.2, skir.pos)
		await J.frames(self, 2)
	sprung_by[0] = (field.last.get("hits", []) as Array).duplicate()
	var hp_hit := float(skir.get("last_damage", 0.0))
	_gate("MB5", spot != Vector3.INF and not minded and sprung and String(field.last.get("form", "")) == "rune" and not (sprung_by[0] as Array).is_empty() and hp_hit > 0.0, "a sigil on open ground goes off under the bandit who comes",
		"cast %s at %s, sprung %s, struck %s" % [sig.get("ok", sig.get("why")), spot, sprung, sprung_by[0]])

	# ---- the marksman and the wall
	for id: String in ["bandit_cleaver", "bandit_skirmisher"]:
		if bool(_rec(id).alive):
			v.combat_encounters._apply_damage_to_target(_rec(id), {"raw_damage": 2000.0, "source": "spell_tick", "hit_stop_ms": 0})
	bow["rallied"] = true                         # (his fellows' fall does not send him running)
	for k in 24:                                  # where nothing of the camp stands between them
		var q := LJ.ground(v, (bow.pos as Vector3) + Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * 13.0)
		if field._wall((bow.pos as Vector3) + Vector3(0.0, 1.4, 0.0), q + Vector3(0.0, 1.0, 0.0)).is_empty() \
				and field._wall((bow.pos as Vector3) + Vector3(0.0, 1.0, 0.0), q + Vector3(0.0, 0.5, 0.0)).is_empty():
			LJ.stand(v, q, bow.pos)
			await J.frames(self, 4)
			break
	var wall := await _cast("Stone Wall", _chest("bandit_marksman"))
	var up := br.standing("ward")
	var wounds := {"shut": 0.0, "open": 0.0}
	var in_wall := {}
	var lodged := {}
	var count := func() -> void:
		for a: Dictionary in v.combat_encounters._enemy_arrows:
			var p := v.combat_encounters._live_arrow(a)
			var hit: Variant = p.last_hit_info.get("collider") if p != null and p.is_lodged() else null
			if p != null and p.is_lodged():
				lodged[p.get_instance_id()] = "%s %.1f m from him" % [(hit as Node).name if is_instance_valid(hit) and hit is Node else "-", p.global_position.distance_to(hero.global_position)]
			if is_instance_valid(hit) and hit is Node and String((hit as Node).name).begins_with("SpellWall"):
				in_wall[p.get_instance_id()] = true
	process_frame.connect(count)
	for key: String in ["shut", "open"]:
		if key == "open":
			br._wards.clear()
			await J.frames(self, 20)
		var feel := func(ev: Dictionary) -> void: wounds[key] = float(wounds[key]) + float(ev.get("damage_applied", 0.0))
		v.combat_encounters.enemy_attack_resolved.connect(feel)
		if not up.is_empty():                       # behind it, straight between the archer and himself
			var w0: Vector3 = up[0].pos
			var end := Time.get_ticks_msec() + 40000
			while Time.get_ticks_msec() < end and (in_wall.size() < 2 if key == "shut" else float(wounds.open) <= 0.0):
				var away := w0 - (bow.pos as Vector3)
				away.y = 0.0
				var spot2 := w0 + away.normalized() * 0.9
				if key == "open":                   # he shifts his ground between shots: a clear line again
					for k in 24:
						var q := LJ.ground(v, (bow.pos as Vector3) + away.normalized().rotated(Vector3.UP, TAU * k / 24.0) * 12.0)
						if field._wall((bow.pos as Vector3) + Vector3(0.0, 1.3, 0.0), q + Vector3(0.0, 0.7, 0.0)).is_empty():
							spot2 = q
							break
				LJ.stand(v, spot2, bow.pos)
				await J.frames(self, 3)
		v.combat_encounters.enemy_attack_resolved.disconnect(feel)
	process_frame.disconnect(count)
	print("INFO archer: alive %s state %s aggro %s swings %s hp %s, %.1f m from him, %s, arrows %s" % [bow.alive, bow.state, bow.aggro, bow.get("swings"), bow.hp, SpellField._flat(bow.pos, hero.global_position), field.statuses("bandit_marksman"), lodged.values()])
	_gate("MB6", up.size() == 1 and in_wall.size() >= 1 and float(wounds.shut) == 0.0 and float(wounds.open) > 0.0, "the wall stops the marksman's arrows; without it they land",
		"cast %s, arrows in the wall %d, wounds behind it %.1f, without it %.1f" % [wall.get("ok", wall.get("why")), in_wall.size(), wounds.shut, wounds.open])
	v.combat_encounters._apply_damage_to_target(bow, {"raw_damage": 2000.0, "source": "spell_tick", "hit_stop_ms": 0})

	# ---- saved and loaded with both standing
	br._runes.clear()
	br._wards.clear()
	await J.frames(self, 30)
	LJ.stand(v, (bow.pos as Vector3) + Vector3(-6.0, 0.0, -6.0))
	await J.frames(self, 10)
	await _cast("Flame Sigil", hero.global_position + Vector3(0.0, 0.2, 2.0))
	await _cast("Stone Wall", hero.global_position + Vector3(2.4, 0.4, 0.0))
	await _until(func() -> bool: return not v.combat_encounters.is_player_in_combat(slot), 12.0)
	var r0 := br.standing("rune")
	var w1 := br.standing("ward")
	if ValleyOrientation.is_asking(v):             # a word of the first evening over the crag: read and put away, as a player must before F9
		await J.press(self, &"ui_cancel")
		await J.frames(self, 20)
	print("INFO before the save: a page open %s, asked %s, a fight %s" % [v._is_any_modal_open(), ValleyOrientation.is_asking(v), v.combat_encounters.is_player_in_combat(slot)])
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	br._runes.clear()
	br._wards.clear()
	await J.frames(self, 30)
	var bare := field._walls.is_empty() and br.standing("rune").is_empty()
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	c = ValleyMagicLife.craft(v)
	br = c.bridge()
	field = SpellField.of(v)
	hero = v.player_actor
	var r1 := br.standing("rune")
	var w2 := br.standing("ward")
	var same := r0.size() == 1 and w1.size() == 1 and str(r0) == str(r1) and str(w1) == str(w2)
	var left1 := int((br._wards[int(w2[0].id)] as Dictionary).remaining_ticks) if not w2.is_empty() else 0
	await J.frames(self, 60)
	var fx := v.spell_form_vfx()
	var drawn := not r1.is_empty() and not w2.is_empty() and fx.standing_id("rune", int(r1[0].id)) > 0 and fx.standing_id("ward", int(w2[0].id)) > 0
	var left2 := int((br._wards.get(int(w2[0].id), {}) as Dictionary).get("remaining_ticks", 0)) if not w2.is_empty() else 0
	_gate("MB7", bare and same and drawn and left2 < left1 and left2 > 0 and field._walls.size() == 1, "a sigil and a wall come back from a save, are drawn and run on",
		"before %s %s, after %s %s; steps %d -> %d; drawn %s, wall bodies %d" % [r0, w1, r1, w2, left1, left2, drawn, field._walls.size()])

	# ---- sanctity
	await J.staff(self, v)
	await J.ready(self, v, "Sanctity Palm")
	_fill()
	var will := v._valley_spells().will_of(hero.actor_id)
	var had_w := float(will.cur)
	var no := {}
	for _try in 3:
		no = await J.cast(self, v, 6000)
		if not no.is_empty():
			break
		print("INFO no cast: hand %s, spell %s, body %s, down %s" % [v._active_archetype(), v._valley_spells().spell_of(slot).name, hero.fsm.state, hero.is_down()])
		await J.staff(self, v)
		await J.ready(self, v, "Sanctity Palm")
	_gate("MB8", c.rot_today(slot) and not bool(no.get("ok", true)) and String(no.get("why", "")) == "rot_today" and float(will.cur) == had_w,
		"sanctity does not answer a hand that used rot today, and takes no Will", "why '%s', Will %.0f -> %.0f" % [no.get("why", "(no cast)"), had_w, will.cur])
	(c._st(slot)["rot_day"]) = -1                # (a night, taken as slept)

	await J.into_barrow(self, v)
	var df := v._dungeon_foes()
	var dead: Array = df.occupants.filter(func(o: Dictionary) -> bool: return bool(o.alive) and SpellField._is_dead(SpellField._row(df, o))) if df != null else []
	if dead.is_empty():
		_gate("MB9", false, "the barrow's dead", "in the dungeon %s, prompt '%s'" % [v._in_dungeon, LJ.prompt(v)])
		await _end(j)
		return
	var hurt := {}
	var o: Dictionary = dead[0]
	for other: Dictionary in df.occupants:
		other.reel_t = 60.0
	var five_down := await _five("Flame", hero.global_position + hero.global_basis.z * 3.0 + Vector3(0.0, 0.5, 0.0))
	var sum := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0)
	_gate("MB10", five_up.size() == 5 and five_down.size() == 5 and float(five_up.min()) > 3.0 and absf(sum.call(five_up) - sum.call(five_down)) < 3.0,
		"five casts in the yard and five in the barrow empty his Will alike", "yard %s, barrow %s" % [five_up, five_down])
	var ai: MonsterAI = o.ai
	for spell: String in ["Flame", "Sanctity Palm", "Sanctity Palm"]:
		var last_blow := hurt.has(spell)
		for _try in 4:
			if last_blow and not bool(o.alive):
				break
			for a in 16:
				var st := df._stand_at(Vector3(o.cell) + Vector3(cos(TAU * a / 16.0), 0.0, sin(TAU * a / 16.0)) * 1.7 / DungeonBestiary.S)
				if st.x >= 0 and not df.wall_between(Vector3(st), o.cell):
					v.world.teleport_player(hero, df.cell_to_world(Vector3(st)) + Vector3(0.0, 0.1, 0.0))
					break
			for other: Dictionary in df.occupants:
				if other.id != o.id:
					other.reel_t = 30.0                  # one at a time
			ai.hp = 1.0 if last_blow else ai.max_hp
			o.reel_t = 6.0
			var heard: Array = []
			var ear := func(h: Dictionary) -> void:
				if String(h.target_id) == String(o.id) and String(h.source) in [SpellField.SRC_HIT, SpellField.SRC_SPREAD]:
					heard.append(float(h.damage) if float(h.damage) < ai.max_hp else ai.max_hp)
			df.combat_hit.connect(ear)
			await _cast(spell, func() -> Vector3: return df.cell_to_world(o.cell) + Vector3(0.0, 0.8, 0.0))
			await J.frames(self, 40)
			df.combat_hit.disconnect(ear)
			if not heard.is_empty() and not last_blow:
				hurt[spell] = heard[0]
				break
	_gate("MB9", float(hurt.get("Sanctity Palm", 0.0)) > float(hurt.get("Flame", 999.0)) * 1.15 and not bool(o.alive) and float(o.rise_at) < 0.0,
		"sanctity strikes the dead harder than flame and they do not rise", "%s: hurt %s, down at last %s, rises at %.1f" % [o.id, hurt, not bool(o.alive), o.rise_at])
	await _end(j)
