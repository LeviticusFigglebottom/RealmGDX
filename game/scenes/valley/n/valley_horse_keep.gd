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
## saves them with her (ValleyMountSave `keep`): {home (cloud WE: the stable that is hers, where it is not Harrow's), belly 0..100, shoes (metres left), owed (copper), day, fed (day the last
## measure of grain lasts to), told (1: she has said she will go home), nag (last day a word was said)}; and, only while somebody is
## out for her or is owed for it, `fetch` and `fee` (ValleyHorseFetch).

const FULL := 100


static func cfg() -> Dictionary:
	return MountData.doc().get("keep", {}) as Dictionary


static func num(key: String) -> int:
	return int(cfg().get(key, 0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((cfg().get("words", {}) as Dictionary).get(key, key)).format(args)


static func fresh(day: int) -> Dictionary:
	return {"belly": FULL, "shoes": num("shoes_m"), "owed": 0, "day": day, "fed": day, "told": 0, "nag": -1}


## "" | "lean" | "hungry"
static func belly_word(rec: Dictionary) -> String:
	var b := int(rec.get("belly", FULL))
	return "hungry" if b < num("hungry_below") else ("lean" if b < num("lean_below") else "")


## "" | "worn" | "gone"
static func shoe_word(rec: Dictionary) -> String:
	var s := int(rec.get("shoes", num("shoes_m")))
	return "gone" if s <= 0 else ("worn" if s < num("worn_below_m") else "")


## What it does to her: {speed, drain}. Never slower than `slowest`.
static func effect(rec: Dictionary) -> Dictionary:
	var by: Dictionary = cfg().get("effects", {})
	var speed := 1.0
	var drain := 1.0
	for k: String in [belly_word(rec), shoe_word(rec)]:
		if by.has(k):
			speed *= float((by[k] as Dictionary).get("speed", 1.0))
			drain *= float((by[k] as Dictionary).get("drain", 1.0))
	return {"speed": maxf(speed, float(cfg().get("slowest", 0.75))), "drain": drain}


## One day of keep. `at`: "stall" | "grass" | "bare" (town, paving, rock, snow). `grain`: measures of his own he carries;
## `coin`: his purse. Changes `rec`; returns {fed: bool, grain: taken, coin: taken, by: "maud"|"grass"|"grain"|"boy"|"", home: bool,
## said: the word to tell ("" none)}.
static func turn(rec: Dictionary, day: int, at: String, winter: bool, grain: int, coin: int) -> Dictionary:
	var out := {"fed": true, "grain": 0, "coin": 0, "by": "", "home": false, "said": ""}
	var before := belly_word(rec)
	rec["day"] = day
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
	if bool(out["fed"]):
		rec["belly"] = mini(FULL, int(rec["belly"]) + num("gain_a_day"))
		rec["told"] = 0
	else:
		rec["belly"] = maxi(0, int(rec["belly"]) - num("winter_loss_a_day" if at == "grass" else ("slate_loss_a_day" if at == "stall" else "loss_a_day")))
	var now := belly_word(rec)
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
	if String(out["said"]) != "":
		rec["nag"] = day
	return out


## `metres` ridden, on hard road or soft ground. True when that made her shoes worn, or lost them.
static func wear(rec: Dictionary, metres: float, hard: bool, carry: Dictionary) -> bool:
	var was := shoe_word(rec)
	carry["m"] = float(carry.get("m", 0.0)) + metres * (1.0 if hard else float(cfg().get("soft_wear", 0.5)))
	var whole := int(floor(float(carry["m"])))
	if whole <= 0:
		return false
	carry["m"] = float(carry["m"]) - float(whole)
	rec["shoes"] = maxi(0, int(rec["shoes"]) - whole)
	return shoe_word(rec) != was


## Cloud WE: the record's `home`: the stable of another town that is hers (absent: Harrow's). Whole centimetres, as her own place.
static func home_of(sid: String, stable: String, keeper: String, door: Vector3) -> Dictionary:
	return {"sid": sid, "stable": stable, "keeper": keeper, "at": [roundi(door.x * 100.0), roundi(door.y * 100.0), roundi(door.z * 100.0)]}


static func door_of(home: Dictionary) -> Vector3:
	var a: Array = home["at"]
	return Vector3(float(a[0]), float(a[1]), float(a[2])) / 100.0


static func _home_ok(h: Variant) -> bool:
	return h is Dictionary and ["sid", "stable", "keeper"].all(func(k: String) -> bool: return (h as Dictionary).get(k) is String) and (h as Dictionary).get("at") is Array \
		and ((h as Dictionary)["at"] as Array).size() == 3 and ((h as Dictionary)["at"] as Array).all(func(v: Variant) -> bool: return ValleyMountSave._whole(v) and absf(float(v)) < 1.0e8)


static func validate(d: Variant) -> String:
	if not (d is Dictionary):
		return "keep must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	for k: String in ["belly", "shoes", "owed", "day", "fed", "told", "nag"]:
		if not ValleyMountSave._whole((d as Dictionary).get(k)):
			return "keep.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	if int(d["belly"]) < 0 or int(d["belly"]) > FULL or int(d["shoes"]) < 0 or int(d["owed"]) < 0:
		return "keep is out of bounds"  # l10n: ok (a save's fault, for the log)
	if (d as Dictionary).has("home") and not _home_ok(d["home"]):
		return "keep.home must name a stable and its place"  # l10n: ok (a save's fault, for the log)
	return ValleyHorseFetch.validate(d as Dictionary)


static func read(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in ["belly", "shoes", "owed", "day", "fed", "told", "nag"]:
		out[k] = int(d[k])
	out["shoes"] = mini(int(out["shoes"]), num("shoes_m"))
	out["owed"] = mini(int(out["owed"]), num("slate_max_cp"))
	if d.has("home"):
		out["home"] = {"sid": String(d["home"]["sid"]), "stable": String(d["home"]["stable"]), "keeper": String(d["home"]["keeper"]),
			"at": (d["home"]["at"] as Array).map(func(v: Variant) -> int: return int(v))}
	ValleyHorseFetch.read(d, out)
	return out
