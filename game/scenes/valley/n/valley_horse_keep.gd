class_name ValleyHorseKeep
extends RefCounted
## Lane N (docs/cloud/n/reach/horse_keep.md): what a horse costs to keep, lightly. No chore: each day's turn looks at
## where she stands.
##   in the open, on grass    she grazes, free (in winter the grass only holds her a while)
##   in her stall             Maud feeds her and chalks it on a slate, settled by itself when he takes her out
##   in town, or on bare ground   a measure of his own grain feeds her some days; without it a stall boy does, for coppers
## Hungry (nothing of all that) she grows lean, then slow, and shows it: paws, snorts, words when he mounts. She never dies
## of it. Hungry to the last she tells him so, and only a day after that walks home to Harrow's Stable and waits there.
## Her shoes wear by the metre ridden, faster on hard road; the farrier fits new ones at the stable.
## Off with player.needs = off. Data: data/ai/mounts.json `keep`. The rules here are pure; ValleyMounts holds the records and
## saves them with her (ValleyMountSave `keep`): {belly 0..100, shoes (metres left), owed (copper), day, fed (day the last
## measure of grain lasts to), told (1: she has said she will go home), nag (last day a word was said)}; and, only while somebody is
## out for her or is owed for it, `fetch` and `fee` (ValleyHorseFetch).

const FULL := 100


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return MountData.doc().get("keep", {}) as Dictionary


static func num(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(cfg().get(key, 0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg().get("words", {}) as Dictionary).get(key, key)).format(args)


static func fresh(day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"belly": FULL, "shoes": num("shoes_m"), "owed": 0, "day": day, "fed": day, "told": 0, "nag": -1}


## "" | "lean" | "hungry"
static func belly_word(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var b := int(rec.get("belly", FULL))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd belly_word:38")
	return "hungry" if b < num("hungry_below") else ("lean" if b < num("lean_below") else "")


## "" | "worn" | "gone"
static func shoe_word(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var s := int(rec.get("shoes", num("shoes_m")))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd shoe_word:44")
	return "gone" if s <= 0 else ("worn" if s < num("worn_below_m") else "")


## What it does to her: {speed, drain}. Never slower than `slowest`.
static func effect(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var by: Dictionary = cfg().get("effects", {})
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd effect:50")
	var speed := 1.0
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd effect:51")
	var drain := 1.0
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd effect:52")
	for k: String in [belly_word(rec), shoe_word(rec)]:
		if by.has(k):
			speed *= float((by[k] as Dictionary).get("speed", 1.0))
			drain *= float((by[k] as Dictionary).get("drain", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd effect:56")
	return {"speed": maxf(speed, float(cfg().get("slowest", 0.75))), "drain": drain}


## One day of keep. `at`: "stall" | "grass" | "bare" (town, paving, rock, snow). `grain`: measures of his own he carries;
## `coin`: his purse. Changes `rec`; returns {fed: bool, grain: taken, coin: taken, by: "maud"|"grass"|"grain"|"boy"|"", home: bool,
## said: the word to tell ("" none)}.
static func turn(rec: Dictionary, day: int, at: String, winter: bool, grain: int, coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"fed": true, "grain": 0, "coin": 0, "by": "", "home": false, "said": ""}
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:64")
	var before := belly_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:65")
	rec["day"] = day
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:66")
	if at == "stall" and int(rec["owed"]) < num("slate_max_cp"):
		rec["owed"] = mini(int(rec["owed"]) + num("stable_day_cp"), num("slate_max_cp"))
		out["by"] = "maud"
	elif at == "grass" and not winter:
		out["by"] = "grass"
	elif int(rec["fed"]) >= day:
		out["by"] = "grain"
	elif grain > 0:
		out["grain"] = 1
		rec["fed"] = day + num("grain_days") - 1
		out["by"] = "grain"
	elif at == "bare" and coin - num("boy_day_cp") >= num("leave_cp"):
		out["coin"] = num("boy_day_cp")
		out["by"] = "boy"
	else:
		out["fed"] = false
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:82")
	if bool(out["fed"]):
		rec["belly"] = mini(FULL, int(rec["belly"]) + num("gain_a_day"))
		rec["told"] = 0
	else:
		rec["belly"] = maxi(0, int(rec["belly"]) - num("winter_loss_a_day" if at == "grass" else ("slate_loss_a_day" if at == "stall" else "loss_a_day")))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:87")
	var now := belly_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:88")
	if at != "stall" and not bool(out["fed"]) and int(rec["belly"]) <= num("home_at"):
		if int(rec["told"]) == 0:
			rec["told"] = 1
			out["said"] = "will_go"
		else:
			rec["told"] = 0
			out["home"] = true
			out["said"] = "went_home"
	elif now != before and now != "" and not bool(out["fed"]):
		out["said"] = now
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:98")
	if String(out["said"]) != "":
		rec["nag"] = day
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd turn:100")
	return out


## `metres` ridden, on hard road or soft ground. True when that made her shoes worn, or lost them.
static func wear(rec: Dictionary, metres: float, hard: bool, carry: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var was := shoe_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:106")
	carry["m"] = float(carry.get("m", 0.0)) + metres * (1.0 if hard else float(cfg().get("soft_wear", 0.5)))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:107")
	var whole := int(floor(float(carry["m"])))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:108")
	if whole <= 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:110")
	carry["m"] = float(carry["m"]) - float(whole)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:111")
	rec["shoes"] = maxi(0, int(rec["shoes"]) - whole)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd wear:112")
	return shoe_word(rec) != was


static func validate(d: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return "keep must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd validate:118")
	for k: String in ["belly", "shoes", "owed", "day", "fed", "told", "nag"]:
		if not ValleyMountSave._whole((d as Dictionary).get(k)):
			return "keep.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd validate:121")
	if int(d["belly"]) < 0 or int(d["belly"]) > FULL or int(d["shoes"]) < 0 or int(d["owed"]) < 0:
		return "keep is out of bounds"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd validate:123")
	return ValleyHorseFetch.validate(d as Dictionary)


static func read(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd read:128")
	for k: String in ["belly", "shoes", "owed", "day", "fed", "told", "nag"]:
		out[k] = int(d[k])
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd read:130")
	out["shoes"] = mini(int(out["shoes"]), num("shoes_m"))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd read:131")
	out["owed"] = mini(int(out["owed"]), num("slate_max_cp"))
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd read:132")
	ValleyHorseFetch.read(d, out)
	zzt = LoadTrace.zz(zzt, "valley_horse_keep.gd read:133")
	return out
