class_name ValleyHorseFetch
extends RefCounted
## Cloud W (lead, 24 December: a horse out of reach is lost for good). She stood where she could not get out by herself, came to no
## whistle, and nobody ever fetched her. Now Maud's lads do, asked at Harrow's Stable, and the ostler of any town in the country does
## (TownDuties row "stray"): one goes out on foot, and after a time that fits the way she stands in her stall, or by the house he was
## asked at. The fee fits the way too, up to `most_cp`; who has not got it owes it, and is fetched no other horse until he has paid.
## Come by her before the lad does (or lose her to a thief, or she walks home) and he turns back: the fee is given back.
##
## All of it stands on her keep's record (ValleyMounts.keep_of), so it is saved with her: `fetch` {due (ValleyOrientation.visible_minute),
## cp, paid (0/1), to (whole centimetres of the place she is brought to, [] for her stall), at (its name)} and `fee` (copper owed).
## Numbers and words: data/ai/mounts.json `fetch`. The horse, her saddlebags and every other player's horses are left as they are.

const CARD_FACTS := ["due", "cp", "paid"]

static var planted_deaf := false        # tests: nobody is ever sent, as before


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return MountData.doc().get("fetch", {}) as Dictionary


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(cfg().get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg().get("words", {}) as Dictionary).get(key, key)).format(args)


## The fee for fetching her from `metres` away.
static func price(metres: float) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(int(num("base_cp")) + int(ceilf(metres / 1000.0 * num("per_km_cp"))), int(num("most_cp")))


## How long the lad is out: there on foot, back leading her; never under `least_min`, never over `most_min`.
static func minutes(metres: float) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(int(ceilf(metres * 2.0 / 1000.0 / maxf(num("walk_kmh"), 0.5) * 60.0 / 10.0)) * 10 + int(num("catch_min")), int(num("least_min")), int(num("most_min")))


static func validate(keep: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if keep.has("fee") and (not ValleyMountSave._whole(keep["fee"]) or int(keep["fee"]) < 0):
		return "keep.fee must be a whole number"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:43")
	if not keep.has("fetch"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:45")
	var f: Variant = keep["fetch"]
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:46")
	if not (f is Dictionary) or not CARD_FACTS.all(func(k: String) -> bool: return ValleyMountSave._whole((f as Dictionary).get(k))):
		return "keep.fetch must name whole numbers"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:48")
	var to: Variant = (f as Dictionary).get("to", [])
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:49")
	if not (to is Array) or not ((to as Array).size() in [0, 3]) or not (to as Array).all(func(q: Variant) -> bool: return ValleyMountSave._whole(q) and absf(float(q)) < 1.0e8):
		return "keep.fetch.to must be a place"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd validate:51")
	return ""


static func read(keep: Dictionary, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if int(keep.get("fee", 0)) > 0:
		out["fee"] = int(keep["fee"])
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd read:57")
	if keep.has("fetch"):
		var f: Dictionary = keep["fetch"]
		out["fetch"] = {"due": int(f["due"]), "cp": int(f["cp"]), "paid": int(f["paid"]), "to": (f.get("to", []) as Array).map(func(q: Variant) -> int: return int(q)), "at": String(f.get("at", ""))}


## The minute the player sees (the Chronicle's own tick goes in steps and runs an hour ahead of it).
static func _now(vm: ValleyMounts) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyOrientation.visible_minute(vm.host)


static func _coin(vm: ValleyMounts, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := vm._session()
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _coin:69")
	return s.surfaces.coin_of(slot) if s != null and s.surfaces != null and s.surfaces.has_player(slot) else 0


static func _his(vm: ValleyMounts, slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return String((vm.owned.get(slot, {}) as Dictionary).get(hid, ValleyMounts.TAKEN)) != ValleyMounts.TAKEN and not vm.is_gone(slot, hid)


static func _owes(vm: ValleyMounts, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sum := 0
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _owes:78")
	for h: Variant in (vm.owned.get(slot, {}) as Dictionary):
		sum += int(vm.keep_of(slot, String(h)).get("fee", 0))
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _owes:80")
	return sum


## The rows for the slot's horses on the card of a yard that stands at `at`: one for each that is out of its reach, one while a lad is
## out for her, one for what he owes. Ids "fetch:<horse>" and "fetchpay".
static func rows(vm: ValleyMounts, slot: int, at: Vector3, awake := true, shut := "") -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:87")
	if planted_deaf:
		return out
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:89")
	var have := _coin(vm, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:90")
	var owes := _owes(vm, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:91")
	if owes > 0:
		out.append({"id": "fetchpay", "text": word("pay", {"price": VoiceWords.money(owes)}), "enabled": awake and have > 0, "hint": word("pay_hint") if awake else shut})
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:93")
	for h: Variant in (vm.owned.get(slot, {}) as Dictionary):
		var hid := String(h)
		var hb := vm.body(slot, hid)
		if hb == null or not _his(vm, slot, hid) or hb.mode == &"stabled" or String(vm.riding.get(slot, "")) == hid:
			continue
		var nm := {"name": String(MountData.horse(hid).get("name", hid))}
		var rec := vm.keep_of(slot, hid)
		if rec.has("fetch"):
			var left := maxi(int(rec["fetch"]["due"]) - _now(vm), 0)
			out.append({"id": "fetch:" + hid, "text": word("out", nm), "enabled": false, "hint": word("out_hint", {"name": nm["name"], "hours": hours(left), "at": String(rec["fetch"]["at"])})})
			continue
		var m := _flat(hb.global_position, at)
		if m <= ValleyMounts.STABLE_NEAR_M:
			continue
		var cp := price(m)
		var can := have >= cp or owes == 0
		out.append({"id": "fetch:" + hid, "text": word("ask" if have >= cp else "ask_owe", nm.merged({"price": VoiceWords.money(cp)})), "enabled": awake and can,
			"hint": shut if not awake else (word("ask_hint", {"hours": hours(minutes(m))}) if can else word("pay_first"))})
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd rows:111")
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


## Some minutes, as one says them.
static func hours(mins: int) -> String:
	var zzt := Time.get_ticks_usec()
	if mins < 50:
		return word("half_hour")
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd hours:122")
	var h := maxi(1, roundi(float(mins) / 60.0))
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd hours:123")
	return word("one_hour") if h == 1 else word("hours", {"n": h})


## Sends somebody for `hid` from the yard at `at` called `place`; `stall`: she is put in her stall there, else she waits before the house.
static func send(vm: ValleyMounts, slot: int, hid: String, at: Vector3, place: String, stall: bool, awake := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row: Array = rows(vm, slot, at, awake).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "fetch:" + hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:129")
	if row.is_empty() or not bool(row[0]["enabled"]):
		return {"ok": false, "error": "not_now", "line": String(row[0]["hint"]) if not row.is_empty() else ""}
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:131")
	var m := _flat(vm.body(slot, hid).global_position, at)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:132")
	var cp := price(m)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:133")
	var pays := _coin(vm, slot) >= cp
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:134")
	if pays:
		vm._keep_pay(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:136")
	var rec := vm.keep_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:137")
	rec["fetch"] = {"due": _now(vm) + minutes(m), "cp": cp, "paid": int(pays), "at": place,
		"to": [] if stall else [roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(at.z * 100.0)]}
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:139")
	if not pays:
		rec["fee"] = int(rec.get("fee", 0)) + cp
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd send:141")
	return {"ok": true, "error": "", "paid": cp if pays else 0, "line": word("sent" if pays else "sent_owe", {"name": String(MountData.horse(hid).get("name", hid)), "hours": hours(minutes(m)), "price": VoiceWords.money(cp)})}


## Pays what the purse can of the fees he owes.
static func pay(vm: ValleyMounts, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cp := mini(_owes(vm, slot), _coin(vm, slot))
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd pay:147")
	if cp <= 0:
		return {"ok": false, "error": "nothing", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd pay:149")
	vm._keep_pay(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd pay:150")
	var left := cp
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd pay:151")
	for h: Variant in (vm.owned.get(slot, {}) as Dictionary):
		var rec := vm.keep_of(slot, String(h))
		var part := mini(left, int(rec.get("fee", 0)))
		if part > 0:
			left -= part
			if int(rec["fee"]) == part:
				rec.erase("fee")
			else:
				rec["fee"] = int(rec["fee"]) - part
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd pay:160")
	return {"ok": true, "error": "", "paid": cp, "line": word("paid", {"price": VoiceWords.money(cp)})}


## A lad on his way for the slot's `hid` comes back with her when his time is up, or turns round when she is no longer lost.
static func tick(vm: ValleyMounts, slot: int, hid: String, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := vm.keep_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:166")
	if not rec.has("fetch"):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:168")
	var f: Dictionary = rec["fetch"]
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:169")
	var nm := {"name": String(MountData.horse(hid).get("name", hid)), "at": String(f["at"]), "price": VoiceWords.money(int(f["cp"]))}
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:170")
	if hb.mode == &"stabled" or String(vm.riding.get(slot, "")) == hid or not _his(vm, slot, hid):
		rec.erase("fetch")
		if int(f["paid"]) == 1:
			vm._keep_pay(slot, -int(f["cp"]))
		elif int(rec.get("fee", 0)) > int(f["cp"]):
			rec["fee"] = int(rec["fee"]) - int(f["cp"])
		else:
			rec.erase("fee")
		vm._keep_tell(slot, hid, word("turned_back" if int(f["paid"]) == 1 else "turned_back_owe", nm))
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:180")
	if _now(vm) < int(f["due"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:182")
	var a := vm._actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:183")
	if a != null and _flat(a.global_position, hb.global_position) < num("not_before_him_m"):
		return                                              # not from before his eyes: the lad is there when he has gone
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:185")
	rec.erase("fetch")
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:186")
	hb.comes = null
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:187")
	if (f["to"] as Array).is_empty():
		vm.stall_again(slot, hid)
	else:
		_stand_by(vm, hb, Vector3(float(f["to"][0]), float(f["to"][1]), float(f["to"][2])) / 100.0)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd tick:191")
	vm._keep_tell(slot, hid, word("brought", nm))


## Before the house she was ordered to: the nearest clear ground round its door, out of the way of who knocks there.
static func _stand_by(vm: ValleyMounts, hb: HorseBody, door: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	vm.show_horse(hb, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _stand_by:197")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _stand_by:198")
	for r: float in [5.0, 6.5, 8.0, 10.0, 12.0]:
		for i in 12:
			var a := TAU * float(i) / 12.0
			var p := Vector3(door.x + sin(a) * r, door.y, door.z + cos(a) * r)
			p.y = vm.terrain.ground_y(p.x, p.z)
			if absf(p.y - door.y) > 1.5 or hb.refuses_at(p, a, true):
				continue
			hb.place(p, a)
			if vm._clear_for(hb):
				return
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd _stand_by:208")
	hb.place(Vector3(door.x + 5.0, vm.terrain.ground_y(door.x + 5.0, door.z), door.z), 0.0)


## What he hears when the whistle has not brought her: that she will not come (`near`: she heard him), and where to ask.
static func whistle_word(vm: ValleyMounts, slot: int, hid: String, near: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if planted_deaf or not _his(vm, slot, hid) or vm.keep_of(slot, hid).has("fetch"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_horse_fetch.gd whistle_word:215")
	return ((word("whistle", {"name": String(MountData.horse(hid).get("name", hid))}) + " ") if near else "") + word("where")
