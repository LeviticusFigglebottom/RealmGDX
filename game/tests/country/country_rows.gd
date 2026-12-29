extends "res://tests/life/life_country.gd"
## Cloud T: the driver of the country rows (test_country_*.gd here): what the old suites prove in Belorgard, played in a village of the
## open country, from New Journey with a player's own settings (no rule set, REALM_REGION as it comes: the switch decides). Over
## life_country.gd and town_drive.gd, which say what is a player command. Not a test: preload it.


## New Journey, seed `seed_val`, no rule touched. False when the journey has no country: then a row here proves nothing.
func begin(tree: SceneTree, tag: String, seed_val := 5) -> bool:
	OS.set_environment("REALM_REGION", "")
	AudioServer.set_bus_mute(0, true)
	var ok: bool = await boot_seed(tree, tag, seed_val, {})
	ok = ok and v.world.region != null and SettlementServices.design_of(v) != null
	return gate("BOOT", ok, "New Journey, no rule touched, has the country")


## The nearest settlement of the country that is not the home valley, whatever its tier.
func next_town() -> Dictionary:
	return nearest(["hamlet", "village", "town", "city"])


func slot() -> int:
	return v.local_slot


func pos() -> Vector3:
	return v.player_actor.global_position


## How far he is from the middle of `rec`.
func off(rec: Dictionary) -> float:
	return Vector2(pos().x, pos().z).distance_to(rec["pos"])


## His feet are on the ground of the country there, and that ground is not Belorgard's page.
func grounded() -> bool:
	return absf(pos().y - float(v.world.ground_y_at(pos().x, pos().z))) < 1.2


## Every house of `rec` that keeps a business: the town's own rows.
func houses(rec: Dictionary) -> Array:
	return tl().businesses(v).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == "s%d" % int(rec["settlement_id"]))


## The house that does `duty` in `rec`, {} when none.
func serves(rec: Dictionary, duty: String) -> Dictionary:
	return TownDuties.house_of(tl(), v, "s%d" % int(rec["settlement_id"]), duty)


## Runs to the house's door and opens its card with E. False: no card of that house.
func knock(b: Dictionary) -> bool:
	for _t in 4:
		await D.go_to(b)
		await D.wait_ground()
		await D.press(&"interact")
		await D.frames(3)
		if tl().card_open() and String(tl().last_card.get("title", "")).contains(String(b["name"])):
			return true
		if tl().card_open():
			await D.click("leave")
		await seconds(1.0)
	print("  [no card at %s: '%s' %s at %.1f h]" % [b["name"], v.interact_prompt(), str(D.card_ids()).left(160), hour()])
	return false


func leave() -> void:
	for id: String in ["back", "leave"]:
		if tl().card_open():
			await D.click(id)


## The first id on the open card that begins with `prefix`, "" when none.
func row(prefix: String) -> String:
	for id: String in D.card_ids():
		if id.begins_with(prefix):
			return id
	return ""


## The next answer he can give ends whoever stands before him with a paper, a toll or a question (the watch, an official).
func money(cp: int) -> void:
	v.session.surfaces.credit_coin(slot(), maxi(0, cp - purse()))      # STAGED: the purse is not what these rows are about


## How far it is from `at` to the nearest town of all, Belorgard among them.
func next_town_from(at: Vector3) -> float:
	var best := Vector2(at.x - v.world.player_spawn.x, at.z - v.world.player_spawn.z).length()
	for r: Dictionary in SettlementServices.design_of(v).settlement_recs:
		if int(r.get("settlement_id", 0)) != 0:
			best = minf(best, Vector2(at.x, at.z).distance_to(r["pos"]))
	return best


## Holds W, his view on `to`, until he is within `stop` metres or `secs` are over: on foot or in the saddle.
func hold_w(to: Vector3, stop := 6.0, secs := 60.0) -> bool:
	var n := int(secs * 60.0)
	Input.action_press(&"move_forward")
	var there := false
	for _i in n:
		var p := pos()
		var d := Vector2(to.x - p.x, to.z - p.z)
		if d.length() <= stop:
			there = true
			break
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = atan2(d.x, d.y) + PI
		await D.tree.physics_frame
	Input.action_release(&"move_forward")
	return there


## A whole day goes by where he stands (STAGED as pass_to_hour is), and it is `h` o'clock.
func next_day(h: float) -> void:
	ValleyLawLife.pass_minutes(v, 720)
	await D.frames(2)
	ValleyLawLife.pass_minutes(v, 720)
	await D.frames(2)
	if absf(hour() - h) > 1.0:
		await pass_to_hour(h)
	await seconds(1.0)
