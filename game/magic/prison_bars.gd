class_name PrisonBars
extends RefCounted
## Cloud SK magic (docs/cloud/sk/reach/magic_river.md): rot on the bars of the road watch's lock-up. A prisoner who
## knows the school lays it on with his bare palm from the cell's own card (ValleyLawLife.open_cell): each of `stages`
## casts takes Will, rot's bite of his own health and minutes of the clock. The guard is at the rail, on his round or
## dozing, hour by hour, and the card says which: at the rail he sees it, from his round he may be back early, dozing he
## may hear the last bar fall. Whoever else of the watch sees him at it calls out too.
## The sentence, the crime and what is owed are ValleyLaw's (eat_bar, caught_at_bars, break_out). Numbers:
## data/magic/walked.json "bars"; words: the theme's. No state here.

const CHOICE := "rot_bars"
const KEY := 7400                      # this use's own keys on the stream


static func rules() -> Dictionary:
	return SpellCraft.rules().get("bars", {})


static func word(id: String, fill: Dictionary = {}) -> String:
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	var w: Dictionary = (d as Dictionary).get("bars", {}) if d is Dictionary else {}
	return String(w.get(id, "")).format(fill)


static func _stage_word(n: int) -> String:
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	var w: Array = ((d as Dictionary).get("bars", {}) as Dictionary).get("state", []) if d is Dictionary else []
	return String(w[clampi(n, 0, w.size() - 1)]) if not w.is_empty() else ""


# ------------------------------------------------------------------ the guard's hours

## "rail" | "round" | "doze": what the guard does in the hour of `tick`. The same for the same journey, day and hour.
static func guard_does(world_seed: int, tick: int, watched_until := 0) -> String:
	if tick < watched_until:
		return "rail"
	var r := rules()
	var h := posmod(tick / 60, 24)
	var night := h >= int(r.get("night_from_h", 21)) or h < int(r.get("night_to_h", 5))
	var row: Dictionary = r.get("night" if night else "day", {})
	var sum := 0
	for k: String in ["rail", "round", "doze"]:
		sum += int(row.get(k, 0))
	var n := RealmRng.draw_int_range(world_seed, 1, RealmRng.STREAM_MAG_WITCH_HUNT, KEY, tick / 60, 0, maxi(0, sum - 1))
	for k: String in ["rail", "round", "doze"]:
		n -= int(row.get(k, 0))
		if n < 0:
			return k
	return "rail"


static func _seed(lw: ValleyLaw) -> int:
	var s := lw.session
	return int(s.get(&"world_seed")) if s != null and s.get(&"world_seed") != null else 1


static func _will(lv: Node) -> Dictionary:
	var a: Variant = lv.get(&"player_actor")
	var sp: Variant = lv.call(&"_valley_spells") if lv.has_method(&"_valley_spells") else null
	return (sp as ValleySpellCaster).will_of((a as RigActor).actor_id) if sp is ValleySpellCaster and a is RigActor else {}


# ------------------------------------------------------------------ the cards

## The cell's card for a prisoner who knows rot: the guard, the bars, and the choice. Nothing for one who does not.
static func on_cell_card(lv: Node, slot: int, spec: Dictionary) -> void:
	var c := ValleyMagicLife.craft(lv)
	var lw := ValleyLaw.of(lv.get(&"session"))
	if c == null or lw == null or rules().is_empty() or not ValleyMagicLife._magic_on(lv) or not c.knows(slot, "schools", "rot"):
		return
	var b := lw.bars(slot)
	(spec["facts"] as Array).append_array([{"k": word("guard"), "v": word(guard_does(_seed(lw), lw.now_tick(), int(b.watched)))},
		{"k": word("bars"), "v": _stage_word(int(b.eaten))}])
	var why := _refused(lv)
	(spec["choices"] as Array).append({"id": CHOICE, "text": word("choice", {"n": int(b.eaten) + 1, "of": int(rules().get("stages", 1))}), "enabled": why == "" and lw.minutes_left(slot) > 0,
		"hint": word(why) if why != "" else word("hint", {"will": int(rules().get("will", 0)), "time": ValleyMagicLife._time_words(int(rules().get("minutes", 0)))})})


## "" | "short" (of Will) | "weak" (the bite would be the end of him).
static func _refused(lv: Node) -> String:
	var a := lv.get(&"player_actor") as RigActor
	if a == null or a.vitals == null or a.vitals.hp <= float(rules().get("bite_hp", 0.0)) + 1.0:
		return "weak"
	return "short" if float(_will(lv).get("cur", 0.0)) < float(rules().get("will", 0.0)) else ""


static func back_card(hours: int) -> Dictionary:
	return {"title": word("back_title"), "body": word("back_body"), "facts": [{"k": word("owed"), "v": VoiceWords.count(hours, "hour")}],
		"choices": [{"id": "go_back", "text": word("back_choice", {"hours": hours}), "enabled": true, "hint": word("back_hint")}]}


## The arrest card's fine is shut to one who owes the rest of a sentence.
static func on_arrest_row(session: Object, slot: int, row: Dictionary) -> void:
	var lw := ValleyLaw.of(session)
	if lw != null and String(row.get("id", "")) == "arrest:pay" and lw.owed_hours(slot) > 0:
		row["enabled"] = false
		row["hint"] = word("no_fine", {"hours": lw.owed_hours(slot)})


# ------------------------------------------------------------------ the work

## Whether the guard comes back early from the round he is on in the hour of `tick`, or (`last`) wakes from his doze.
static func finds(world_seed: int, slot: int, tick: int, does: String, last: bool) -> String:
	var n := RealmRng.draw_int_range(world_seed, slot + 2, RealmRng.STREAM_MAG_WITCH_HUNT, KEY + 1, tick / 60, 0, 99)
	if does == "rail":
		return "seen"
	if does == "round" and n < int(rules().get("back_pct", 0)):
		return "back"
	return "heard" if does == "doze" and last and n < int(rules().get("hears_pct", 0)) else ""


## One cast on the bars. {ok, out, caught: "" | "seen" | "back" | "heard", line}.
static func lay(lv: Node, slot: int) -> Dictionary:
	var out := {"ok": false, "out": false, "caught": "", "line": ""}
	var c := ValleyMagicLife.craft(lv)
	var lw := ValleyLaw.of(lv.get(&"session"))
	if c == null or lw == null or not lw.serving(slot) or not c.knows(slot, "schools", "rot"):
		return out
	var why := _refused(lv)
	if why != "":
		out.line = word(why)
		return out
	out.ok = true
	var a := lv.get(&"player_actor") as RigActor
	var w := _will(lv)
	w["cur"] = float(w.cur) - float(rules().get("will", 0.0))
	a.vitals.hp = maxf(1.0, a.vitals.hp - float(rules().get("bite_hp", 0.0)))
	c.note_rot(slot)
	if lv.has_method(&"spell_form_vfx") and DisplayServer.get_name() != "headless":
		(lv.call(&"spell_form_vfx") as SpellFormVfx).play("rot", "touch", a.global_position + Vector3.UP, a.global_position + Vector3(sin(a.face_yaw), 1.1, cos(a.face_yaw)), {"quiet": true})
	var t0 := lw.now_tick()
	out.caught = finds(_seed(lw), slot, t0, guard_does(_seed(lw), t0, int(lw.bars(slot).watched)), int(lw.bars(slot).eaten) + 1 >= int(rules().get("stages", 1)))
	if out.caught == "" and _watch_sees(lv, a.global_position):
		out.caught = "seen"
	ValleyLawLife.pass_minutes(lv, int(rules().get("minutes", 0)))
	if out.caught != "":
		var more := int(rules().get("more_hours", 0))
		lw.caught_at_bars(slot, more, int(rules().get("watch_hours", 0)))
		out.line = word(out.caught, {"hours": more})
		return out
	var n := lw.eat_bar(slot)
	if n < int(rules().get("stages", 1)):
		out.line = word("laid", {"left": int(rules().get("stages", 1)) - n})
		return out
	var pl := ValleyLawLife.of(lv).places(lv)
	var r := lw.break_out(slot, pl.get("cell", a.global_position))
	out.out = bool(r.get("ok", false))
	out.line = word("out", {"hours": int(r.get("owed_h", 0))})
	return out


## Whether one of the watch who walks the town stands where he sees it (the witness rule every crime has).
static func _watch_sees(lv: Node, at: Vector3) -> bool:
	var dl: ValleyDeeds = (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter") as ValleyDeedsPresenter if lv.has_method(&"_deeds_presenter") else null
	if dl == null or pr == null:
		return false
	dl.ensure()
	var watch := pr.observers().filter(func(o: Dictionary) -> bool:
		var id := int(o.get("id", 0))
		if not dl.store.persons.has(id):
			return bool(o.get("watch", false))      # a country town's own watch, not in the store yet (ValleyLawTowns)
		return dl.store.token(int(dl.store.persons[id].role)) == &"role.guard")
	return not CrimeWitness.witnesses(dl.store, dl.join_slot(int(lv.get(&"local_slot"))), 0, at, watch, Callable(pr, &"_los")).is_empty()


# ------------------------------------------------------------------ what is seen of it (with a display only)

## The eaten bars, black and crooked, in the grass before the gate: as many as are gone now, all of them while he is at large.
static func draw_marks(lv: Node, props: Node3D, pl: Dictionary) -> void:
	var lw := ValleyLaw.of(lv.get(&"session"))
	if lw == null or not pl.has("cell") or props == null:
		return
	var slot := int(lv.get(&"local_slot"))
	var n := int(rules().get("stages", 0)) if lw.owed_hours(slot) > 0 else int(lw.bars(slot).eaten)
	var had := props.get_node_or_null(^"EatenBars") as Node3D
	if n == (int(had.get_meta(&"n")) if had != null else 0):
		return
	if had != null:
		had.free()
	if n <= 0:
		return
	var root := Node3D.new()
	root.name = "EatenBars"
	root.set_meta(&"n", n)
	props.add_child(root)
	var to: Vector3 = (pl.cell_door as Vector3) - (pl.cell as Vector3)
	root.position = (pl.cell as Vector3) + to * 0.72
	root.rotation.y = atan2(to.x, to.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.12, 0.07)
	mat.roughness = 1.0
	for i in n:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.0625, 0.0625, 0.9 - 0.2 * i)
		bar.mesh = box
		bar.material_override = mat
		bar.position = Vector3(-0.35 + 0.35 * i, 0.05, 0.1 * i)
		bar.rotation.y = 0.5 - 0.6 * i
		root.add_child(bar)
