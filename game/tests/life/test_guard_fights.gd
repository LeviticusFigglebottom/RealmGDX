extends "res://tests/life/test_life_thief_country.gd"
## Cloud X: who says "I will not go quietly" has answered. The guard fights him, and nobody asks again before that fight has stopped (T found eight
## cards in fifty seconds, and his hands stopped at each). In a town of the near country, by keys and card buttons; what is staged is said there.
##   GF1  he refuses and stands there: the guard fights, his blows land, and no card comes up while it goes on, 20 s long
##   GF2  beaten down he is asked again
##   GF3  he refuses, draws and puts up his weapon: the guard stops and asks
##   GF4  he refuses and gets away: no card for ESCAPED_S, wherever the guard is
##   GF0  PLANTED: as it was, a shove and no fight: GF1's rule is red
##   godot --headless --path game --script res://tests/life/test_guard_fights.gd

var g_key := ""


func lv() -> LivingValley:
	return c.v


func fighting() -> bool:
	return g_key != "" and (lv().town_fighters().fights(g_key) or lv().land_fighters().fights(g_key))


func asked() -> bool:
	return "arrest:jail" in c.D.card_ids()


## {cards, fought_s, hp: lowest} over `s` seconds while he stands there.
func stands(s: float) -> Dictionary:
	var out := {"cards": 0, "fought_s": 0.0, "hp0": lv().player_actor.hp, "hp": lv().player_actor.hp, "hands": 0}
	var t := 0.0
	while t < s:
		await c.seconds(0.25)
		t += 0.25
		out["fought_s"] += 0.25 if fighting() else 0.0
		out["hp"] = minf(float(out["hp"]), lv().player_actor.hp)
		if asked():
			out["cards"] += 1
			break
	out["s"] = t
	return out


## The card is before him; he says no.
func refuses() -> void:
	g_key = String(c.v.session.deeds.arrest_goal(_slot()).get("guard_key", ""))
	await c.D.click("arrest:resist")
	await c.seconds(0.5)


func _run() -> void:
	c = LC.new()
	if not c.gate("GF", await c.boot_seed(self, "guard_fights", 1, {}), "New Journey with the near country"):
		quit(await c.end("GUARD FIGHTS"))
		return
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
	town = recs[0]
	await c.pass_to_hour(11.0)
	await c.into(town)
	if not c.gate("GFa", await steal(town) and await watch_comes(150.0) >= 0.0, "a theft before eyes, and the watch stands before him", ""):
		quit(await c.end("GUARD FIGHTS"))
		return
	var me := lv().player_actor
	# ---- as it was
	TownFighters.planted_talks_on = true
	var was_grace: float = c.v._deeds_presenter()._resist_grace
	await refuses()
	var old := await stands(3.0)
	TownFighters.planted_talks_on = false
	c.gate("GF0", float(old["fought_s"]) == 0.0, "PLANTED: a shove, and no fight", "%s, before %.0f" % [str(old), was_grace])
	c.v._deeds_presenter()._resist_grace = 0.0        # STAGED: the wait of that way is not waited out
	c.gate("GFb", await watch_comes(60.0) >= 0.0, "he is asked once more", "")
	# ---- he stands there
	me.vitals.max_hp = 400.0                       # STAGED: he bears it for the twenty seconds that are measured
	me.hp = 400.0
	await refuses()
	var st := await stands(20.0)
	c.gate("GF1", int(st["cards"]) == 0 and float(st["fought_s"]) > 15.0 and float(st["hp"]) < float(st["hp0"]), "no card while the guard fights, and his blows land", str(st))
	# ---- down
	me.hp = 1.0
	var down := await stands(60.0)
	c.gate("GF2", int(down["cards"]) == 1 or c.law().serving(_slot()), "beaten down he is asked again", "%s down %s yields %s" % [str(down), me.is_down(), me.yielded])
	# ---- drawn and put up
	me.hp = 400.0
	for _i in 120:                              # he gets up first; the card stays before him
		if not me.is_down():
			break
		await c.seconds(0.25)
	if not asked():
		await watch_comes(90.0)
	if asked():
		await refuses()
		var fought := fighting()
		await c.D.press(&"attack")
		await c.seconds(1.0)
		var drew := TownFighters._weapon_out(me)
		var up := await stands(60.0)
		say("refusing: guard %s, row %s, down %s, charges %d" % [g_key, str(lv().land_fighters().rows.size()), me.is_down(), c.law().charges_here(_slot()).size()])
		c.gate("GF3", fought and drew and int(up["cards"]) == 1, "he puts up what he drew, and is spoken to", "fought %s drew %s %s" % [fought, drew, str(up)])
	# ---- away
	if asked():
		await refuses()
		var chased := fighting()
		var at := me.global_position
		var far := Vector2(at.x, at.z) + (Vector2(at.x, at.z) - Vector2(town["pos"])).normalized() * 60.0
		await c.go(far)
		var t0 := Time.get_ticks_msec()
		var away := await stands(ESCAPED - 2.0)
		c.gate("GF4", chased and int(away["cards"]) == 0, "away from him he has a while", "fought %s, %s, %d ms" % [chased, str(away), Time.get_ticks_msec() - t0])
	quit(await c.end("GUARD FIGHTS"))


const ESCAPED := 12.0
