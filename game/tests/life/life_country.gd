extends RefCounted
## Cloud X roles: the driver of the two country tests (test_life_law_country, test_life_home_country), over town_drive.gd (which
## says what is a player command). From New Journey with the country on, seed 5: a city, a town and a village of other
## peoples round Belorgard. Not a test: preload it.

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var checks := 0
var fails := 0


func gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func boot(tree: SceneTree, tag: String) -> bool:
	return await boot_seed(tree, tag, 5, TD.COUNTRY)


func boot_seed(tree: SceneTree, tag: String, seed_val: int, knobs: Dictionary) -> bool:
	D = TD.new(tree, tag)
	var j: Dictionary = await D.boot("", seed_val, knobs)
	v = D.v
	if not bool(j.get("ok", false)):
		print("  boot: ", j)
		return false
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")          # the guided road's offer, set aside by its button
	await D.frames(10)
	return true


func tl() -> TownLife:
	return ValleyLife.of(v).provider("townlife") as TownLife


func law() -> ValleyLaw:
	return ValleyLawLife.of(v).law(v)


func life() -> ValleyLawLife:
	return ValleyLawLife.of(v)


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func hour() -> float:
	return TownLife.hour_of(v)


## The nearest country settlement of tier `tier`: its record.
func nearest(tiers: Array) -> Dictionary:
	var p0 := v.player_actor.global_position
	var best: Dictionary = {}
	for r: Dictionary in SettlementServices.design_of(v).settlement_recs:
		if int(r.get("settlement_id", 0)) == 0 or not (String(r.get("tier", "")) in tiers):
			continue
		if best.is_empty() or Vector2(p0.x, p0.z).distance_to(r["pos"]) < Vector2(p0.x, p0.z).distance_to(best["pos"]):
			best = r
	return best


func go(p: Vector2) -> void:
	await D.run_to(LJ.ground(v, Vector3(p.x, 0.0, p.y)))


## Runs into the town and waits until its people are about.
func into(rec: Dictionary) -> void:
	await go(rec["pos"])
	for _i in 600:
		var tw := life().towns_of(v).town(int(rec["settlement_id"]))
		if tw != null and tw.live and not tw.agents.is_empty():
			break
		await D.tree.physics_frame
	await seconds(1.0)


func seconds(s: float) -> void:
	for _i in ceili(s * 60.0):
		await D.tree.physics_frame


## STAGED: the hours pass by the call every wait in the game ends in (ValleyOrientation.pass_minutes), not by the rest key.
func pass_to_hour(h: float) -> void:
	var m := int(fposmod(h * 60.0 - hour() * 60.0, 1440.0))
	while m > 0:
		ValleyLawLife.pass_minutes(v, mini(m, 60))
		m -= 60
		await D.frames(2)
	await seconds(1.0)


func walk_and_press(at: Vector3, stop := 1.2) -> String:
	await D.run_to(at, at, stop)
	var words := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(3)
	return words


func card_text() -> String:
	var card: Control = v.hud_orchestrator.interaction_card
	var out: Array = []
	for n: Node in card.find_children("*", "Label", true, false):
		out.append((n as Label).text)
	for n2: Node in card.find_children("*", "RichTextLabel", true, false):
		out.append((n2 as RichTextLabel).text)
	return " | ".join(PackedStringArray(out))


func save_load() -> void:
	await D.press(&"quick_save")
	await D.frames(6)
	await D.press(&"quick_load")
	await D.frames(40)
	if D.launcher != null and D.launcher.active_world is LivingValley:
		v = D.launcher.active_world as LivingValley
	D.v = v
	await seconds(1.0)


func end(name: String) -> int:
	if D != null and D.by_mouse:
		gate("MOUSE", D.mouse_clicks > 0 and D.mouse_bad.is_empty(), "%d rows of cards pressed with the pointer alone" % D.mouse_clicks, " | ".join(D.mouse_bad))
	print("%s: %s" % [name, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	if D != null:
		D.finish()
		await D.frames(4)
	return 0 if fails == 0 else 1
