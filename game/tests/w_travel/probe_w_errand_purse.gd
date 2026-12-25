extends "res://tests/w_travel/test_w_trading_days_live.gd"
## Cloud W, no test: the purse of a man who runs errands, ten days (docs/cloud/w/THREE_PURSES.md). New Journey; every morning he takes what the
## guild, the temple and the lord ask in talk, what hangs on Belorgard's board that a man can fetch and carry, and the letters for the villages,
## as long as the day has hours; each is done by the books' own calls (offer_of, accept, tell, turn_in, _errand_done), the goods bought at the
## stalls' price, the way by the road post's hours. Bed and board as test_w_trading_days_live found them (keep=19).
##   godot --headless --path game --script res://tests/w_travel/probe_w_errand_purse.gd -- [seed=1] [days=10] [keep=19]
const JOB_H := 1.0              # to be asked, to go there and to say it, inside Belorgard's walls
var keep := 19


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("keep="):
			keep = int(a.get_slice("=", 1))
	D = TD.new(self, "w_errands_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v)
	v = D.v
	if not bool(j.get("ok", false)):
		quit(1)
		return
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	sf = v.session.surfaces
	ValleyMounts.of(v).grant_horse(0, "bramble", "earned")
	await _frames(40)
	ValleyOrientation.pass_minutes(v, posmod(8 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(20)
	var qb: ValleyQuestBoard = v.session.quest_board
	var bk := qb.errand_book()
	var hb := ValleyHamlets.book(v)
	var began := _purse()
	print("ERRANDS seed %d | purse %d" % [seed_v, began])
	for d in days:
		var h := 8.0
		var p0 := _purse()
		var log := PackedStringArray()
		for giver: String in ["rowan_ash", "odile_vane", "ser_aldric"]:
			var q := bk.offer_of(0, giver)
			if q.is_empty() or h > 17.0:
				continue
			var id := String(q["template_id"])
			bk.accept(0, id)
			h += JOB_H
			log.append(await _job(bk, id, String((bk.row(id)["goal"] as Dictionary).get("tell", ""))))
		for n: Dictionary in qb.notices(0):
			var qid := String(n["quest_id"])
			if h > 17.0 or not ValleyErrands.is_errand_quest(qid) or bool(n["accepted"]):
				continue
			qb.accept(0, qid)
			h += JOB_H
			log.append(await _job(bk, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX), ""))
		for e: Dictionary in hb.errands(0).duplicate():
			if String(e["state"]) != "posted":
				continue
			var plan := v.session.plan_settlement_travel(0, String(e["sid"]).to_int())
			var way := float(plan.get("travel_hours", 3.0))
			if h + 2.0 * way + 1.0 > 20.0:
				continue
			qb.accept(0, HamletBook.QUEST + String(e["id"]))
			ValleyHamlets.of(v)._errand_done(v, 0, String(e["key"]), String(e["id"]), {"menu": []})
			h += 2.0 * way + 1.0
			log.append("%s to %s, %.1f h there: %d" % [e["kind"], e["v"]["village"], way, e["pay"]])
		TownLife.new().pay(v, -mini(keep, _purse()))
		print("| %d | %s | %.1f | %d | %+d |" % [d + 1, "; ".join(log) if not log.is_empty() else "nothing to run", h - 8.0, _purse(), _purse() - p0])
		ValleyOrientation.pass_minutes(v, 1440)
		await _frames(30)
	print("ERRANDS seed %d | began %d, ended %d, %+.1f a day clear" % [seed_v, began, _purse(), float(_purse() - began) / days])
	await D.finish()
	quit(0)


## One job done: its goods bought, its word told, the pay taken.
func _job(bk: ValleyErrands, id: String, tell: String) -> String:
	var g: Dictionary = bk.row(id)["goal"]
	var p0 := _purse()
	if tell != "":
		bk.tell(0, tell)
	elif String(g.get("good", "")) != "":
		for _k in int(g.get("count", 0)) - sf.goods_of(0, StringName(String(g["good"]))):
			var ask := sf.buy_price(StringName(String(g["good"])))
			if _purse() < ask:
				return "%s: not the coin for it" % id
			TownLife.new().pay(v, -ask)
			sf.credit_goods(0, StringName(String(g["good"])), 1)
	var r := bk.turn_in(0, id)
	await _frames(2)
	return "%s: %+d%s" % [id, _purse() - p0, "" if bool(r["ok"]) else " (%s)" % r.get("error", "")]
