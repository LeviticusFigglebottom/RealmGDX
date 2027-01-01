extends "res://tests/pr/pr_play_blind.gd"
## Cloud PR, the lead's order of 30 December: thirty days in one world, by keys and card buttons, by one of three people.
## A measure, NOT a CI test (it asserts nothing and is in no list).
##
##   godot --headless --path game --script res://tests/pr/pr_month.gd -- --preset=old_empire --seed=1 --kind=worker --tag=oe_worker --out=/dir [--days=30]
##   python3 -I tools/pr_worlds/month_table.py /dir/oe_worker.json       one row a day
##
## kind=worker   the mill race in the morning, the face, the wood or a strip by turns, the sale, a promise kept to a neighbour,
##               then what he saves for: tools, a strip, a plot, a house
##      fighter  the board's dangers, a road by day, what bars it, the wood after dark every third day; when the purse is low, a shift
##      trader   the stalls' prices twice a day, buys what is cheap and sells it when it is dear, takes sides in every quarrel
## All three: the board each morning and one offer of it taken when none is open, the errand followed, whoever calls heard, four
## people spoken with in the evening, a bed. F5 and F9 every fifth evening: what came back otherwise than it was saved is a fault.
## What stands far off he is SET DOWN before (`how.tp` counts), as pr_play_blind does.
##
## The file: pr_play_blind's (`log`: only what stood on the screen or was said in his hearing) and `days`: one row a day with
## what the code knows: coin by source, what is open to him, the Chronicle's events of the day, what stands of his deeds.

var kind := "worker"
var land: ValleyLand
var rows_of_days: Array = []
var _src := {}                 # where today's coin came from and went to
var _doing_for := ""           # the source a change of the purse is put down to
var _c0 := 0
var _ev_n := 0
var _today := {}
var _bought := {}              # good -> [how many, for how much]


func _initialize() -> void:
	opt["kind"] = "worker"
	opt["days"] = "30"
	super()


# ------------------------------------------------------------------ the purse, by source

func _for(what: String) -> void:
	var c := p.purse()
	if _doing_for != "" and c != _c0:
		_src[_doing_for] = int(_src.get(_doing_for, 0)) + c - _c0
	_c0 = c
	_doing_for = what


func did(what: String) -> void:
	(_today["did"] as Array).append("%s %s" % [_clock(), what])
	note("act", "", what)


# ------------------------------------------------------------------ the land's cards

func hour() -> float:
	return float(posmod(p.tick(), 1440)) / 60.0


## Before `id`'s place, E, its card. False when the key gives it to something else.
func land_card(id: String) -> bool:
	if land.card_open() and land._card_place == id:
		return true
	await close()
	var at := land.place_pos(id)
	if at == Vector3.ZERO:
		return false
	await come(at, 1.4)
	for k in 9:
		p.look_at(at)
		await p.frames(3)
		if String(v.interact_target().get("id", "")) == "land:" + id or String((v.key_use().get("pick", {}) as Dictionary).get("ref", "")) == id:
			await p.key("E")
			await p.frames(6)
			if land.card_open():
				return true
		var a := TAU * k / 8.0
		await p.walk_keys(at + Vector3(sin(a), 0, cos(a)) * 1.6, 0.4, 2.0)
	return false


func offered(id: String) -> bool:
	return land.card_open() and land.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c.get("enabled", true)))


func pick(id: String) -> Dictionary:
	if not offered(id):
		return {}
	land.last_result = {}
	(land.card().choice_button_at(land.choice_index(id)) as Button).pressed.emit()
	await p.frames(4)
	var said := String(land.last_result.get("line", ""))
	if said != "":
		note("card", "At work", said)
	return land.last_result


func breath(want: float) -> void:
	var t0 := Time.get_ticks_msec()
	while (v.player_actor.vitals.stamina < want or v.player_actor.vitals.winded > 0.0) and Time.get_ticks_msec() - t0 < 25000:
		await p.frames(1)


## One trade until `until` o'clock, or until it gives nothing. How often it gave something.
func labour(place: String, tool_id: String, act: String, stamina: float, until: float) -> int:
	_for("work")
	var gave := 0
	var dry := 0
	var said := ""
	if tool_id != "" and not land.has_tool(v.local_slot, tool_id):
		if not await land_card(place) or not offered("buy:" + tool_id):
			did("I could not get a %s (purse %d)." % [tool_id, p.purse()])
			await close()
			return 0
		await pick("buy:" + tool_id)
		did("I bought a %s." % tool_id)
	while hour() < until and hour() >= 5.0 and dry < 4:
		await breath(stamina + 1.0)
		if not await land_card(place):
			did("I could not get to work at the %s." % place)
			break
		if not offered(act):
			break
		var r := await pick(act)
		var n := maxi(int(r.get("caught", 0)), int(r.get("qty", 0)))
		gave += int(n > 0)
		if n == 0 and String(r.get("line", "")) == said:
			break                       # told twice in the same words that there is nothing left: he goes
		said = String(r.get("line", ""))
		dry = 0 if n > 0 else dry + 1
	await close()
	did("Work at the %s: it gave something %d times." % [place, gave])
	return gave


func goods() -> Dictionary:
	var out_ := {}
	for g: StringName in ValleyLand.LAND_GOODS:
		var q := land._goods(v.local_slot, g)
		if q > 0:
			out_[String(g)] = q
	return out_


func sell_goods() -> void:
	_for("sale")
	if not await land_card("buyer"):
		did("Nobody bought what I had at %s." % _clock())
		return
	var c := p.purse()
	if offered("order:give"):
		await pick("order:give")
		did("I kept a promise to a neighbour.")
	if offered("order:take"):
		await pick("order:take")
		did("I promised a neighbour something.")
	for g: String in goods():
		if offered("sell:" + g):
			await pick("sell:" + g)
	await close()
	if p.purse() != c:
		did("I sold what I had for %d." % (p.purse() - c))


## The forge's shift: a few steps from the forge, E, the smith's question.
func forge() -> void:
	_for("work")
	var c := p.purse()
	await close()
	await come(v.world.smithy_pos, 4.0)
	for k in 4:
		var from := v.player_actor.global_position      # turned from the smith, whose talk would take the key
		p.look_at(from + (from - v.world.smithy_pos) if String(v.interact_target().get("id", "")) != "" else v.world.smithy_pos)
		await p.frames(4)
		await p.key("E")
		await p.frames(8)
		QP.LJ.take_shift(v)
		await p.frames(8)
		if v._is_any_modal_open():
			show("At the forge", words_now())
			await close()
		if p.purse() > c:
			did("A shift at the forge: %d." % (p.purse() - c))
			return
		await p.walk_keys(v.world.smithy_pos + Vector3(sin(k * 1.5), 0, cos(k * 1.5)) * 3.5, 0.5, 2.0)
	did("No shift at the forge.")


## A meal at the hatch and a drink at the well, when he needs them.
func table() -> void:
	_for("meals")
	var n := ValleyNeeds.of(v)
	if n == null or not n.active():
		return
	for a: Array in [["hatch", "hunger"], ["well", "thirst"]]:
		if float(v.session.livelihoods.needs_disease.state_of(v.local_slot).get(a[1], 0.0)) < 30.0:
			continue
		var at := n.point(a[0])
		await come(at, 1.4)
		for k in 6:
			p.look_at(at)
			await p.frames(3)
			if String(v.interact_target().get("id", "")) == "needs:" + String(a[0]):
				await p.key("E")
				await p.frames(6)
				if p.card_ids().has("meal"):
					await p.press_card("meal")
					await p.frames(4)
				break
			await p.walk_keys(at + Vector3(sin(k), 0, cos(k)) * 1.4, 0.4, 2.0)
		await close()


## Whoever stands about because of a notice he took: each is gone to and heard, and gets the first answer that is no "later".
func pleas_round() -> void:
	_for("errands")
	var pl := ValleyLife.of(v).provider("pleas") as ValleyPleas
	var been := {}
	for _k in 5:
		var next := {}
		for x: Dictionary in (pl.spots(v) if pl != null else []):
			if not been.has("%s:%s" % [x["qid"], x["role"]]):
				next = x
				break
		if next.is_empty():
			return
		been["%s:%s" % [next["qid"], next["role"]]] = true
		p.doing = "going to speak with " + String(next["who"])
		var pr := await _stand_before(next["pos"], String(next["who"]))
		if pr == "":
			did("I went to %s and could not speak with them." % next["who"])
			continue
		var n0: int = out.log.size()
		await _hear_out("About a notice (%s)" % pr)
		var said: Array = out.log.slice(n0).filter(func(e: Dictionary) -> bool: return e.kind == "act")
		did("I spoke with %s. %s" % [next["who"], " ".join(PackedStringArray(said.map(func(e: Dictionary) -> String: return e.text)))])


## The recruiting serjeant: signs for a week when a war is on, answers the roll, takes his discharge.
func serjeant() -> void:
	_for("service")
	var sv := ValleyService.of(v)
	if sv == null:
		return
	var at := sv.post_pos()
	if at == Vector3.ZERO or not at.is_finite():
		return
	await come(at, 1.4)
	p.look_at(at)
	for _i in 30:
		await p.frames(2)
		if sv.last_prompt != "":
			break
	if sv.last_prompt == "":
		return
	await p.key("E")
	await p.frames(8)
	show("The recruiting serjeant", card_words())
	for want: String in ["roll", "discharge", "terms:", "sign:"]:
		for id: String in p.card_ids():
			if id.begins_with(want) and not id.ends_with(":30") and await p.press_card(id):
				await p.frames(8)
				show("The recruiting serjeant, then", card_words())
				did("At the serjeant's post: %s." % id.get_slice(":", 0))
				break
	await close()


# ------------------------------------------------------------------ the three kinds

func work_day(d: int) -> void:
	await labour("fishing", "rod", "cast", 6.0, 11.0)
	match d % 3:
		0: await labour("quarry", "pick", "dig", 30.0, 17.0)
		1:
			await licence()
			await labour("hunt", "bow", "hunt", 35.0, 17.0)
		2:
			if p.purse() > 60:
				await strip()
			if hour() < 14.0:
				await forge()
	await sell_goods()
	await wishes()


## Where the game is the ruler's an honest man buys the hunter's leave, from the page of the laws on the board.
func licence() -> void:
	var book := RealmLawBook.of(v.session)
	if book == null or not book.stands("forest_law") or book.days_left(v.local_slot, "hunt_until") > 0:
		return
	_for("licence")
	if await use("deeds_board", ValleyDeeds.NOTICE_BOARD_POS) and await p.press_card("laws"):
		await p.frames(8)
		show("The laws of the realm", card_words())
		for id: String in p.card_ids():
			if id.contains("hunt") and await p.press_card(id):
				await p.frames(8)
				break
	await close()
	did("The hunter's leave: %s." % ("bought" if book.days_left(v.local_slot, "hunt_until") > 0 else "not to be had"))


func strip() -> void:
	_for("land")
	if not land.rented(v.local_slot):
		if await land_card("field") and offered("rent"):
			await pick("rent")
			did("I rented a strip of land.")
	if await land_card("field"):
		for a: String in ["harvest", "till"]:
			if offered(a):
				await breath(26.0)
				await land_card("field")
				await pick(a)
				did("On my strip: %s." % a)
		for c: String in land.crops_in_season():
			if await land_card("field") and offered("sow:" + c):
				await pick("sow:" + c)
				did("I sowed %s." % c)
				break
		if offered("water"):
			await pick("water")
	await close()


## What he saves for, up the ladder N has laid: a plot, the plans, the stages, a bed of his own.
func wishes() -> void:
	_for("home")
	var hs := ValleyHomestead.of(v)
	var sl := v.local_slot
	var was := "%s/%d" % [hs.phase(sl), hs.stage(sl)]
	for id: String in ["buy_plot", "plan:plot_shopfront", "carry:stone", "carry:timber", "carry:iron", "buy:stone", "buy:timber", "buy:iron", "hire"]:
		if p.purse() < 60:
			break
		if hs.table_choices(sl).any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c.get("enabled", true))):
			hs.choose(sl, id)
			p.how["code"] += 1                 # the plot's table is chosen from without its key: counted
			await p.frames(4)
	var now := "%s/%d" % [hs.phase(sl), hs.stage(sl)]
	if now != was:
		did("My own house: %s, now %s." % [was, now])


func fight_day(d: int) -> void:
	_for("errands")
	await follow_marks()
	if d % 3 == 1:
		await serjeant()
	_for("road")
	await road_walk(d, float(opt.road_s))
	did("I was out on the road.")
	if p.purse() < 60 or v.player_actor.hp < 40.0:
		await forge()
	if d % 3 == 2:
		_for("road")
		await wait_until(19.5)
		await road_walk(d + 1, float(opt.road_s) * 0.7, p.tick() - posmod(p.tick(), 1440) + 23 * 60)
		did("I was out after dark.")


func trade_day(d: int) -> void:
	_for("errands")
	await follow_marks()
	if p.purse() < 60:
		await forge()                      # no wares without coin
	elif d % 4 == 0:                       # a day at home, among the people whose quarrels he has taken sides in
		await wait_until(9.0)
		await quarrels(60.0)
		await stalls()
	else:
		await wait_until(8.0)
		var home := await trip()
		if home and hour() < 14.0:
			await trip()


## By the wayfarers' post: what its card says is worth carrying is bought here, taken there, sold, and he comes home by the post of
## that town the same day. False when nothing pays or no way was open. He is SET DOWN at the post and the stalls (`tp`).
func trip() -> bool:
	_for("trade")
	var out_ := await _leg("")
	if not out_:
		return false
	for _k in 3:
		if v.world.hamlet_index_at(v.player_actor.global_position) == 0:
			return true
		if not await _leg("home"):
			await p.idle(2.0)
	note("fault", "", "I could not get home by the road post.")
	return v.world.hamlet_index_at(v.player_actor.global_position) == 0


func _post_rec() -> Dictionary:
	var post := ValleyRoadTravel.of(v).town_post(v.world.hamlet_index_at(v.player_actor.global_position)) if v.world.region != null else {}
	if not post.is_empty():
		return post
	var st := ValleyWaystoneStones.find(v)
	return st.placed["waystone_wayfarer"] if st != null and st.placed.has("waystone_wayfarer") else {}


func _before(at: Vector3, to: Vector3) -> void:
	v.world.teleport_player(v.player_actor, Vector3(at.x, float(v.world.ground_y_at(at.x, at.z)) + 0.05, at.z))
	p.how["tp"] += 1
	await _held()
	p.look_at(to)
	await p.frames(4)


## The country holds him until the ground there is live.
func _held() -> void:
	var t0 := Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - t0 < 90000:
		await p.frames(1)
	await p.frames(10)


func _open_post() -> bool:
	var rec := _post_rec()
	if rec.is_empty():
		return false
	for _k in 3:
		await close()
		await _before(rec["use"], rec["pos"])
		await p.key("E")
		await p.frames(6)
		if p.card_ids().has("refuse") and p.card_ids().has("pay"):      # somebody of the realm's stands in the way with a question
			show("Somebody stopped me", card_words())
			await p.press_card("pay")
			await p.frames(10)
			continue
		if Array(p.card_ids()).any(func(x: String) -> bool: return x.begins_with("trip_")):
			return true
	return false


## The stalls where he stands: [where to stand, where to look].
func _counters() -> Array:
	var out_: Array = []
	if v.world.hamlet_index_at(v.player_actor.global_position) == 0:
		var dp := v._deeds_presenter()
		for i in 5:
			var at := dp.stall_front_at(i, v.player_actor.global_position.y)
			if at.x != 0.0 or at.z != 0.0:
				out_.append(at)
		return out_
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v)):
		if String(pt["kind"]) == "stall" and int((pt["rec"] as Dictionary).get("settlement_id", 0)) == v.session.active_settlement_id:
			out_.append(pt["pos"])
	return out_


## Before a counter, E, its card.
func _counter(at: Vector3) -> bool:
	await close()
	for k in 8:
		var a := TAU * k / 8.0
		await _before(at + Vector3(sin(a), 0.0, cos(a)) * 1.5, at)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.frames(6)
			if Array(p.card_ids()).any(func(x: String) -> bool: return x.begins_with("buy")):
				return true
			await close()
	return false


## Everything he carries to sell is sold here, wherever it brings more than it cost.
func _sell_here() -> void:
	for at: Vector3 in _counters():
		if _bought.is_empty():
			return
		if not await _counter(at):
			continue
		for g: String in _bought.keys():
			var c := p.purse()
			var per := float(_bought[g][1]) / maxf(1.0, float(_bought[g][0]))
			var n := 0
			while int(_bought[g][0]) > n and _price("sell:" + g) > per * 0.8 and await p.press_card("sell:" + g):
				await p.frames(4)
				n += 1
			if n > 0:
				did("In %s I sold %s, %d times, for %d; one had cost me %.1f." % [v.session.settlement_name(v.session.active_settlement_id), g, n, p.purse() - c, per])
				_bought[g] = [int(_bought[g][0]) - n, int(_bought[g][1]) - roundi(per * n)]
				if int(_bought[g][0]) <= 0:
					_bought.erase(g)
	await close()


## One way by the post: the best of what its card says ("" ), or home with whatever its word for home names.
func _leg(where: String) -> bool:
	if not await _open_post():
		did("The road post would not serve me.")
		await close()
		return false
	var rt := ValleyRoadTravel.find(v)
	show("The road post", card_words())
	var rx := RegEx.create_from_string("Worth carrying there: (.+), (\\d+) coppers? at the stalls here and (\\d+) coppers? there")
	var best := {}
	for x: Dictionary in rt.destinations(v.local_slot):
		var idx := int(x["idx"])
		if not p.card_ids().has("trip_%d" % idx) or (where == "home" and idx != 0):
			continue
		var h := float((x["plan"] as Dictionary).get("travel_hours", 0.0))
		var m := rx.search(rt.price_word(v.local_slot, int(x["settlement_id"])))      # the words of the row's own hint
		var row := {"idx": idx, "name": String(x["name"]), "good": "", "gain": 0.0, "hours": h}
		if m != null:
			for g: StringName in ValleySurfaces.BASE_PRICES:
				if ValleySurfaces.display_name(g).to_lower() == m.get_string(1).to_lower():
					row["good"] = String(g)
			row["gain"] = float(int(m.get_string(3)) - int(m.get_string(2))) / maxf(0.5, h)
			row["there"] = int(m.get_string(3))
		if where == "" and (hour() + h * 2.0 > 18.5 or (String(row["good"]) == "" and _bought.is_empty())):
			continue
		if best.is_empty() or float(row["gain"]) > float(best["gain"]):
			best = row
	await close()
	if best.is_empty():
		did("Nothing on the road post was worth the way.")
		return false
	if String(best["good"]) != "":
		var g := String(best["good"])
		for at: Vector3 in _counters():
			if not await _counter(at) or not p.card_ids().has("buy:" + g):
				continue
			var c := p.purse()
			var n := 0
			while n < 10 and p.purse() - _price("buy:" + g) > 25 and _price("buy:" + g) > 0 and _price("buy:" + g) < float(best["there"]) * (1.0 - 0.07 * n) and await p.press_card("buy:" + g):
				await p.frames(4)
				n += 1
			if n > 0:
				var had: Array = _bought.get(g, [0, 0])
				_bought[g] = [int(had[0]) + n, int(had[1]) + c - p.purse()]
				did("I bought %s, %d times, for %d, to sell in %s." % [g, n, c - p.purse(), best["name"]])
				break
	if not await _open_post():
		return false
	var from := v.world.hamlet_index_at(v.player_actor.global_position)
	if not await p.press_card("trip_%d" % int(best["idx"])):
		await close()
		return false
	await p.frames(60)
	await _held()
	var party: Dictionary = rt.party_of(v.local_slot)
	if not party.is_empty():
		show("On the road: %s" % String(party.get("kind", "")), card_words())
		var pickd := QP.choose(p.card_ids(), ["escort", "help", "listen", "news", "ride", "pay"], ["fight", "raid", "rob"])
		if pickd != "" and await p.press_card(pickd):
			await p.frames(10)
			did("On the road (%s) I answered: %s." % [party.get("kind", ""), pickd])
			show("Then", card_words())
	rt.close_card()
	await p.frames(6)
	await _held()
	if v.world.hamlet_index_at(v.player_actor.global_position) == from:
		did("I set out for %s and did not get there." % best["name"])
		return false
	did("I came to %s at %s." % [best["name"], _clock()])
	await _sell_here()
	return true


## Every stall: what he holds is sold where it brings a tenth more than he gave; the cheapest thing against its fair price is
## bought with a third of the purse.
func stalls() -> void:
	_for("trade")
	var dp := v._deeds_presenter()
	var opened := 0
	for i in 5:
		var at := dp.stall_front_at(i, v.player_actor.global_position.y)
		if at.x == 0.0 and at.z == 0.0:
			break
		if not await use("deeds_stall", at, 1.2):
			await close()
			continue
		opened += 1
		show("A market stall", card_words())
		var bought := ""
		for id: String in p.card_ids():
			var g := id.get_slice(":", 1)
			if id.begins_with("sell:") and _bought.has(g):
				var c := p.purse()
				var per := float(_bought[g][1]) / maxf(1.0, float(_bought[g][0]))
				var n := 0
				while n < 12 and int(_bought[g][0]) > n and _price(id) >= per * 1.1 and p.card_ids().has(id) and await p.press_card(id):
					await p.frames(4)
					n += 1
				if n > 0:
					did("I sold %s, %d times, for %d; one had cost me %.1f." % [g, n, p.purse() - c, per])
					_bought[g] = [int(_bought[g][0]) - n, int(_bought[g][1]) - roundi(per * n)]
					if int(_bought[g][0]) <= 0:
						_bought.erase(g)
		for id: String in p.card_ids():
			var g := id.get_slice(":", 1)
			var fair := float(ValleySurfaces.BASE_PRICES.get(StringName(g), 0))      # what the townsfolk call a fair season's price
			if id.begins_with("buy:") and bought == "" and not _bought.has(g) and p.purse() > 60 and _price(id) > 0 and _price(id) <= fair * 0.85:
				var c := p.purse()
				var n := 0
				while n < 6 and p.purse() > c * 2 / 3 and p.card_ids().has(id) and await p.press_card(id):
					await p.frames(4)
					n += 1
				if p.purse() < c:
					bought = g
					_bought[g] = [n, c - p.purse()]
					did("I bought %s, %d times, for %d." % [g, n, c - p.purse()])
		await close()
	if opened == 0:
		did("No stall served me at %s." % _clock())


## The price on a button of the stall's card (the last number in its words); 0 when there is none.
func _price(id: String) -> int:
	var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", id) as Button
	var n := 0
	var words := String(QP.LJ.StallHand.row(v, id).get("text", "")) if QP.LJ.StallHand.is_open(v) else (b.text if b != null else "")
	if words != "":
		for m: RegExMatch in RegEx.create_from_string("\\d+").search_all(words):
			n = int(m.get_string())
	return n


## The board: what is done is handed in, then it is read and, with nothing open, one offer taken.
func board_day() -> void:
	if await use("deeds_board", ValleyDeeds.NOTICE_BOARD_POS):
		for id: String in p.card_ids():
			if id.begins_with("turn_in:"):
				var b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", id) as Button
				var words := b.text if b != null else id
				if await p.press_card(id):
					await p.frames(8)
					did("I handed in at the board: " + words)
		await close()
	await read_board(true)


## He stands in the square for `sec` seconds; two who quarrel he goes up to and takes the first side offered.
func quarrels(sec: float) -> void:
	p.doing = "standing about in the square"
	await p.go(Vector3(0, 0, -8), 3.0)
	var m := ValleyLife.of(v).provider(ValleyMatters.NAME) as ValleyMatters
	var t0 := Time.get_ticks_msec()
	while m != null and Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await p.frames(10)
		var st := m.state()
		if String(st.get("phase", "")) == "linger":
			var spot: Array = st["spot"]
			await p.go(Vector3((spot[0].x + spot[1].x) * 0.5, 0.0, (spot[0].y + spot[1].y) * 0.5), 2.4)
			await p.frames(8)
			var pr := p.hud_prompt()
			await p.key("E")
			await p.frames(8)
			show("Two were quarrelling (%s)" % pr, card_words())
			for id: String in p.card_ids():
				if (id.begins_with("side:") or id.begins_with("work:")) and await p.press_card(id):
					await p.frames(8)
					did("I took a side in a quarrel (%s)." % id)
					show("Then", card_words())
					break
			await close()
			return


# ------------------------------------------------------------------ a day's row

func open_row(d: int) -> void:
	_today = {"day": d, "did": [], "log0": out.log.size(), "purse0": p.purse(), "hp0": roundi(v.player_actor.hp)}
	_src = {}
	_c0 = p.purse()
	_doing_for = ""


func close_row() -> void:
	_for("")
	var s := v.session
	var ch: Object = s.chronicle
	var ev: Array = []
	for e: Dictionary in ch.call(&"events_since", _ev_n, 0.0, false):
		ev.append({"id": int(e["id"]), "kind": int(e["kind"]), "place": int(e.get("place", 0)), "imp": snappedf(float(e.get("importance", 0.0)), 0.01), "text": String(e.get("text", "")).left(200)})
	_ev_n = int(ch.call(&"event_count"))
	var here := s.active_settlement_id
	_today["events"] = ev.filter(func(e: Dictionary) -> bool: return e["place"] == here or e["imp"] >= 0.3).slice(0, 40)
	_today["events_all"] = ev.size()
	_today["home"] = here
	_today["coin"] = _src.duplicate()
	_today["purse1"] = p.purse()
	_today["hp1"] = roundi(v.player_actor.hp)
	_today["needs"] = p.needs()
	_today["open"] = p.quests()
	_today["situations"] = (ch.call(&"get_active_situations", here) as Array).map(func(x: Variant) -> String: return str(x).left(160))
	_today["prices"] = ch.call(&"get_settlement_prices", here)
	_today["deeds"] = (s.deeds.log as Array).size() if s.deeds != null else -1
	_today["last_deeds"] = (s.deeds.log as Array).slice(-3).map(func(x: Variant) -> String: return str(x).left(200)) if s.deeds != null else []
	_today["skills"] = p.skills()
	_today["items"] = p.items()
	_today["house"] = "%s/%d" % [ValleyHomestead.of(v).phase(v.local_slot), ValleyHomestead.of(v).stage(v.local_slot)]
	_today["log1"] = out.log.size()
	_today["wall_s"] = Time.get_ticks_msec() / 1000
	_today["errors"] = p.trap.count
	_today["mem_mb"] = [OS.get_static_memory_usage() >> 20, _rss_mb(), int(Performance.get_monitor(Performance.OBJECT_COUNT))]
	rows_of_days.append(_today)
	out["days"] = rows_of_days
	print("== DAY %d: purse %d -> %d %s, hp %d, open %d, events %d, mem %s, did %s" % [_today["day"], _today["purse0"], _today["purse1"], str(_src), _today["hp1"], (_today["open"] as Array).size(), ev.size(), str(_today["mem_mb"]), " / ".join(PackedStringArray(_today["did"]))])
	write_all()


## What the whole process holds, MB (Linux; -1 elsewhere).
static func _rss_mb() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			return int(l.trim_prefix("VmRSS:").strip_edges().get_slice(" ", 0)) / 1024
	return -1


# ------------------------------------------------------------------ F5, F9

func snapshot() -> Dictionary:
	var s := v.session
	return {"purse": p.purse(), "minute": int(s._current_chronicle_tick()), "hp": roundi(v.player_actor.hp), "quests": str(p.quests()), "items": _plain(p.items()), "skills": _plain(p.skills()),
		"deeds": (s.deeds.log as Array).size() if s.deeds != null else -1, "goods": _plain(goods()), "house": ValleyHomestead.of(v).phase(v.local_slot), "marks": str(_marks().keys()),
		"events": int(s.chronicle.call(&"event_count")), "homes": str(ValleyHomes.of(s).to_dict(v.local_slot) if ValleyHomes.of(s) != null else {}).md5_text()}


## A table's words whatever the order it was filled in: a load may list the same things otherwise.
static func _plain(d: Dictionary) -> String:
	return JSON.stringify(d, "", true)


func save_and_load() -> void:
	await close()
	var a := snapshot()
	await p.key("F5")
	for _i in 600:
		await p.frames(2)
		if _i > 10 and not bool(v.autosave_manager.call(&"is_saving_quick")):
			break
	await p.key("F9")
	await p.frames(60)
	v = p.j.launcher.active_world as LivingValley
	p.v = v
	land = ValleyLand.of(v)
	var b := snapshot()
	var off: Array = []
	for k: String in a:
		if str(a[k]) != str(b[k]):
			off.append("%s: %s -> %s" % [k, str(a[k]).left(160), str(b[k]).left(160)])
	_today["save"] = off
	p.log_row("F5, F9", "came back as saved" if off.is_empty() else "OTHERWISE: " + "; ".join(PackedStringArray(off)), "key")


# ------------------------------------------------------------------ the month

func _run() -> void:
	p = QP.new(self, String(opt.tag))
	kind = String(opt.kind)
	var wall := Time.get_ticks_msec()
	if not await _boot():
		quit(1)
		return
	land = ValleyLand.of(v)
	await close()
	var rest: Array = []
	_texts(p.j.launcher, rest, 700)
	for t: String in rest:
		_rest[t] = true
	_ev_n = int(v.session.chronicle.call(&"event_count"))
	out.meta["kind"] = kind
	stands_his_ground = kind == "fighter"
	every_story = true
	goes_along = false                       # he waits the days of a story out in the town, for the days are what is measured
	probe("arrival")
	open_row(0)
	await p.go(Vector3(0, 0, -8), 3.0)
	await read_square()
	await talk_round(2, 60.0)
	await read_board(true)
	_for("bed")
	await wait_until(18.0)
	await talk_round(3, 60.0)
	await bed()
	close_row()
	var first := _day() - 1
	while _day() - first <= int(opt.days):         # days of the calendar: a story may take him along for two of them
		var d := _day() - first
		open_row(d)
		_for("errands")
		if v._is_any_modal_open():
			await close()
		if p.quests().is_empty() or took == "":
			took = ""
			took_line = ""
		await board_day()
		await answer_caller()
		await follow_errand()
		await pleas_round()
		if took != "":
			await follow_marks()
		await table()
		if d % 4 == 1:
			await read_square(true)
		match kind:
			"worker":
				await work_day(d)
			"fighter": await fight_day(d)
			"trader": await trade_day(d)
		_for("errands")
		await follow_errand()                    # who waits "by day" or "in the evening"
		_for("evening")
		write_all()
		await answer_caller()
		await table()
		await wait_until(18.5)
		await quarrels(25.0)
		await talk_round(4, 90.0)
		await appointments()
		if d % 5 == 0:
			await save_and_load()
		_for("bed")
		await bed()
		var on := _day() - first
		if on == d:                                 # no bed was to be had, or he lay down after midnight: the night is waited out
			await _night_through()
		close_row()
		_followed_reset()
	print("== DONE %s: wall %d s, errors %d, how %s, clock %s" % [opt.tag, (Time.get_ticks_msec() - wall) / 1000, p.trap.count, str(p.how), p.clock_str()])
	write_all()
	await p.finish()
	quit(0)


## Who waits for him tonight he goes to at the hour: the wait key's own row for it ("wait until ..."), at most twice an evening.
func appointments() -> void:
	_for("errands")
	await follow_errand()
	for _k in 2:
		if ValleyStories.next_meeting_in(v).is_empty() or int(ValleyStories.next_meeting_in(v)["minutes"]) > 6 * 60:
			return
		await close()
		await p.key("N")
		await p.frames(8)
		if not ValleyRest.of(v).choice_ids().has("wait_meeting") or not await p.press_card("wait_meeting"):
			await close()
			return
		await p.frames(12)
		await QP.LJ.through_night(self, v)
		await p.frames(12)
		await follow_errand()


func _night_through() -> void:
	var from := _day()
	for _k in 16:
		if _day() > from and hour() >= 6.0:
			return
		await close()
		await p.key("N")
		await p.frames(8)
		var ids := ValleyRest.of(v).choice_ids()
		for want: String in ["wait_dawn", "wait_hour"]:
			if ids.has(want) and await p.press_card(want):
				break
		await p.frames(12)
		await QP.LJ.through_night(self, v)
		await p.frames(12)


## Marks he has been to are worth another walk after three days; what is no more on the map is forgotten.
func _followed_reset() -> void:
	var m := _marks()
	for k: String in _followed.keys():
		if not m.has(k):
			_followed.erase(k)
	for k: String in m:
		if not _followed.has(k):
			_followed[k] = false
