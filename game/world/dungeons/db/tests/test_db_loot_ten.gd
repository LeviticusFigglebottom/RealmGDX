extends SceneTree
## Cloud DB play, item 4 (docs/cloud/db/LOOT_TEN.md): loot over ten dungeons. A New Journey hero (StartGear of a
## discipline) clears ten real site plans in a row through the live loot path (SiteLoot.after_progress -> SiteLootRoller
## manifest -> ItemLedger add_site_find), for 12 kind mixes and sizes on 3 world seeds (SiteLootTen), and every run is
## held to the bands:
##   LT1 he takes up at once at least USED_MIN finds (better than his kit by its own numbers, or a hole filled)
##   LT2 few he throws away: at most THROWN_MAX finds worse than his kit that sell for under SiteLootTen.SELL_MIN, and
##       at most NO_USE_MAX finds of no use at all (those, plus relics and curios no buyer in town takes)
##   LT3 no find outclasses the smith: every weapon, shield and piece of armour found is at most OUTCLASS x the best the
##       city smith's rack makes of the same base, and the best weapon found at most OUTCLASS x the rack's best weapon
##   LT4 the coin and the market goods of ten ordinary dungeons buy at least a horse and never a house in town (the Town
##       Merchant House's deed); with the dragon's hoard, never the manor
##   LT5 the same seed gives the same run
##   LT6 planted fault: a catalogue whose uniques are gilt masterwork (finds outclass the best smithable piece) fails LT3
##   LT7 planted fault: coin and goods x10 (ten dungeons buy a house) fails LT4
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_loot_ten.gd [-- --table]

const SEEDS := [1, 2, 3]
const USED_MIN := 3
const THROWN_MAX := 3
const NO_USE_MAX := 8
const OUTCLASS := 1.02

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


## The bands one run breaks ([] = none).
static func breaks(r: Dictionary, pr: Dictionary, rack: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var tag := "%s s%d" % [String(r.id), int(r.seed)]
	if int(r.used) < USED_MIN:
		out.append("LT1 %s: took up only %d" % [tag, int(r.used)])
	if int(r.thrown) > THROWN_MAX or int(r.thrown) + int(r.trophy) > NO_USE_MAX:
		out.append("LT2 %s: %d thrown, %d of no use" % [tag, int(r.thrown), int(r.thrown) + int(r.trophy)])
	if float(r.worst_ratio) > OUTCLASS:
		out.append("LT3 %s: %s is %.2fx the smith's best of its base" % [tag, String(r.worst_find), float(r.worst_ratio)])
	if float(r.best_find_power) > float(rack.power) * OUTCLASS:
		out.append("LT3 %s: %s (%.0f) beats the smith's best weapon %s (%.0f)" % [tag, String(r.best_find), float(r.best_find_power), String(rack.base), float(rack.power)])
	var found := int(r.coin) + int(r.goods_cp)
	if bool(r.grand):
		if found >= int(pr.manor):
			out.append("LT4 %s: %d cp with the dragon's hoard buys the manor (%d)" % [tag, found, int(pr.manor)])
	elif found < int(pr.horse) or found >= int(pr.town_house):
		out.append("LT4 %s: %d cp found (a horse %d, a house %d)" % [tag, found, int(pr.horse), int(pr.town_house)])
	return out


func _initialize() -> void:
	var table := "--table" in OS.get_cmdline_user_args()
	var data := CraftingData.new()
	var pr := SiteLootTen.prices(data)
	var rack := SiteLootTen.rack_best(data)
	print("  town: %s; the city smith's best weapon: %s (%.0f a minute)" % [str(pr), String(rack.base), float(rack.power)])
	var bad: Array[String] = []
	var rows: Array = []
	var by_band := {"used": [], "thrown": [], "no_use": [], "found": [], "ratio": []}
	for spec: Dictionary in SiteLootTen.RUNS:
		for sd: int in SEEDS:
			var r := SiteLootTen.run(spec, sd)
			rows.append(r)
			bad.append_array(breaks(r, pr, rack))
			(by_band.used as Array).append(int(r.used))
			(by_band.thrown as Array).append(int(r.thrown))
			(by_band.no_use as Array).append(int(r.thrown) + int(r.trophy))
			if not bool(r.grand):
				(by_band.found as Array).append(int(r.coin) + int(r.goods_cp))
			(by_band.ratio as Array).append(float(r.worst_ratio))
	for b: String in bad.slice(0, 12):
		print("     " + b)
	var lt := func(prefix: String) -> int:
		return bad.filter(func(s: String) -> bool: return s.begins_with(prefix)).size()
	var n := rows.size()
	_ok(lt.call("LT1") == 0, "LT1 %d runs: he takes up %d..%d finds at once (at least %d)" % [n, (by_band.used as Array).min(), (by_band.used as Array).max(), USED_MIN])
	_ok(lt.call("LT2") == 0, "LT2 thrown away %d..%d (at most %d); of no use with relics %d..%d (at most %d)" % [(by_band.thrown as Array).min(), (by_band.thrown as Array).max(), THROWN_MAX,
		(by_band.no_use as Array).min(), (by_band.no_use as Array).max(), NO_USE_MAX])
	_ok(lt.call("LT3") == 0, "LT3 no find outclasses the smith: the strongest is %.2fx the city smith's best of its base (at most %.2f)" % [(by_band.ratio as Array).max(), OUTCLASS])
	_ok(lt.call("LT4") == 0, "LT4 ten ordinary dungeons find %d..%d cp (a horse %d, a house %d); the dragon's road never buys the manor (%d)" % [(by_band.found as Array).min(), (by_band.found as Array).max(),
		int(pr.horse), int(pr.town_house), int(pr.manor)])
	# LT5
	var again := SiteLootTen.run(SiteLootTen.RUNS[5], 2)
	var first: Dictionary = rows[5 * SEEDS.size() + 1]
	_ok(int(again.coin) == int(first.coin) and int(again.used) == int(first.used) and str(again.used_names) == str(first.used_names), "LT5 the same seed gives the same run (%s: %d cp, %d taken up)" % [String(again.id), int(again.coin), int(again.used)])
	# LT6: a catalogue whose uniques are gilt masterwork
	var cat0 := SiteLootCatalog.get_default()
	var gilt: Dictionary = cat0.cat.duplicate(true)
	for id: String in (gilt.uniques as Dictionary):
		var u: Dictionary = gilt.uniques[id]
		if String(u.get("base", "")).begins_with("wpn.") or String(u.get("base", "")).begins_with("arm."):
			u["tier"] = "masterwork_gilt"
	SiteLootCatalog._cache = SiteLootCatalog.from_dicts(cat0.rules, gilt)
	var red6: Array[String] = []
	for i in [0, 4, 9]:
		for b2: String in breaks(SiteLootTen.run(SiteLootTen.RUNS[i], 1), pr, rack):
			if b2.begins_with("LT3"):
				red6.append(b2)
	SiteLootCatalog._cache = cat0
	_ok(not red6.is_empty(), "LT6 planted fault, gilt masterwork uniques: caught (%s)" % (red6[0] if not red6.is_empty() else "missed"))
	# LT7: coin x10
	SiteLootTen.fault = "coin_x10"
	var red7: Array[String] = []
	for i in [0, 2, 6]:
		for b3: String in breaks(SiteLootTen.run(SiteLootTen.RUNS[i], 1), pr, rack):
			if b3.begins_with("LT4"):
				red7.append(b3)
	SiteLootTen.fault = ""
	_ok(red7.size() == 3, "LT7 planted fault, coin x10: %d of 3 runs caught (%s)" % [red7.size(), red7[0] if not red7.is_empty() else "missed"])
	if table:
		_table(rows, pr, rack)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _table(rows: Array, pr: Dictionary, rack: Dictionary) -> void:
	print("| run | seed | hero | tiers | finds | wanted and used | opens play | read | sold (cp) | thrown | no buyer | coin | goods | found | with gear sold | strongest find vs smith | best weapon found | buys |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in rows:
		var found := int(r.coin) + int(r.goods_cp)
		var buys: Array[String] = []
		for k: String in ["horse", "cottage", "town_house", "manor"]:
			if found >= int(pr[k]):
				buys.append(k.replace("_", " "))
		print("| %s | %d | %s | %s | %d | %d | %d | %d | %d (%d) | %d | %d | %d | %d | %d | %d | %.2f | %s %.0f (%.2f of %s) | %s |" % [String(r.id), int(r.seed), String(r.disc), String(r.tiers), int(r.finds), int(r.used), int(r.play), int(r.read),
			int(r.sold), int(r.sold_cp), int(r.thrown), int(r.trophy), int(r.coin), int(r.goods_cp), found, found + int(r.sold_cp), float(r.worst_ratio),
			String(r.best_find), float(r.best_find_power), float(r.best_find_power) / maxf(1.0, float(rack.power)), String(rack.base), ", ".join(PackedStringArray(buys)) if not buys.is_empty() else "-"])
	for r: Dictionary in rows:
		if int(r.seed) == 1:
			print("- %s: took up %s; threw away %s; sold %s; no buyer: %s; goods %s; in hand at the end: %s; protection %.3f -> %.3f" % [String(r.id), ", ".join(PackedStringArray(r.used_names)),
				", ".join(PackedStringArray(r.thrown_names)) if not (r.thrown_names as Array).is_empty() else "nothing", ", ".join(PackedStringArray(r.sold_names)) if not (r.sold_names as Array).is_empty() else "nothing",
				", ".join(PackedStringArray(r.trophy_names)) if not (r.trophy_names as Array).is_empty() else "nothing", str(r.goods), String(r.in_hand), float(r.protection0), float(r.protection1)])
