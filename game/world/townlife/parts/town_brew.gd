class_name TownBrew
extends RefCounted
## Cloud CT part `brew`: rent a business's bench and brew there through the town's real station crafting
## (StationCraft, game/crafting/station_craft.gd), so the thing made is a real item in the slot's ItemLedger with its
## quality and worth, sellable like any other brewed piece.
##
## An act with `"handler": "brew"` carries its own `brew` block (all nouns and words are data):
##   station, recipe, material, mode     StationCraft's station id and choices (simple mode makes it in one call)
##   buy_supply (bool)                   short of the recipe's herbs? buy the station keeper's lot first (station_buy)
##   bought, made, short_herbs, short_funds, failed   words, filled with {lot} {price} {item} {band} {worth} {rent} {money}
##   bands                               four quality words, worst first (cut at BANDS)
## The act's `cost` is the bench's rent: charged only when something is brewed (as a {coin: -cost} effect), with the
## act's own effects after it. Everything goes through ValleySession.submit_sim_command with the local slot, so the
## purse, the herbs and the ledger move by the same rules as at the walked town's own bench.

const BANDS: Array[float] = [0.35, 0.6, 0.8]


func handle(_tl: Object, lv: Node, _biz: Dictionary, act: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bw: Dictionary = act.get("brew", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:21")
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:22")
	var money := String(TownCatalog.top().get("money_word", ""))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:23")
	var fail := {"ok": false, "text": TownModel.fill(String(bw.get("failed", "")), {"money": money}), "effects": []}
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:24")
	if s == null or not s.has_method(&"submit_sim_command"):
		return fail
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:26")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:27")
	var station := String(bw.get("station", ""))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:28")
	var recipe := String(bw.get("recipe", ""))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:29")
	var material := String(bw.get("material", ""))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:30")
	if not StationCraft.STATION_SPECS.has(station):
		return fail
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:32")
	var rent := maxi(0, int(act.get("cost", 0)))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:33")
	var sc := StationCraft.of(s)
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:34")
	var need := StationCraft.needs(station, recipe, material)
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:35")
	var lines: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:36")
	if String(act.get("text", "")) != "":
		lines.append(String(act["text"]))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:38")
	if not sc.shortfall(s, slot, need).is_empty():
		if not bool(bw.get("buy_supply", false)) or sc.supply_left_today(s, slot, station) <= 0:
			return {"ok": false, "text": TownModel.fill(String(bw.get("short_herbs", "")), {"money": money}), "effects": []}
		var price := sc.supply_price(s, station)
		if int(ctx.get("money", 0)) < price + rent:
			return {"ok": false, "text": TownModel.fill(String(bw.get("short_funds", "")), {"price": price, "money": money}), "effects": []}
		var b: Dictionary = s.call(&"submit_sim_command", slot, &"station_buy", {"station": station}) as Dictionary
		if not bool(b.get("ok", false)):
			return {"ok": false, "text": TownModel.fill(String(bw.get("short_herbs", "")), {"money": money}), "effects": []}
		var br: Dictionary = b.get("result", {}) as Dictionary
		lines.append(TownModel.fill(String(bw.get("bought", "")), {"lot": String(br.get("lot", "")), "price": int(br.get("price_cp", price)), "money": money}))
		if not sc.shortfall(s, slot, need).is_empty():
			return {"ok": false, "text": " ".join(lines + [TownModel.fill(String(bw.get("short_herbs", "")), {"money": money})]), "effects": []}
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:51")
	var args := {"station": station, "recipe": recipe, "material": material, "mode": String(bw.get("mode", "simple"))}
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:52")
	var r: Dictionary = s.call(&"submit_sim_command", slot, &"station_craft", args) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:53")
	if not bool(r.get("ok", false)):
		lines.append(String(fail["text"]))
		return {"ok": false, "text": " ".join(lines), "effects": []}
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:56")
	var made: Dictionary = r.get("result", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:57")
	var bands: Array = bw.get("bands", []) as Array
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:58")
	lines.append(TownModel.fill(String(bw.get("made", "")), {"item": String(made.get("display_name", "")), "worth": int(made.get("fair_cp", 0)),
		"band": band_word(bands, float(made.get("quality01", 0.0))), "rent": "%d %s" % [rent, money], "money": money}))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:60")
	var effects: Array = []
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:61")
	if rent > 0:
		effects.append({"coin": -rent})  # theme-lint: ok (the town-life effect key, TOWN_LIFE.md section 3)
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:63")
	effects.append_array((act.get("effects", []) as Array).duplicate(true))
	zzt = LoadTrace.zz(zzt, "town_brew.gd handle:64")
	return {"ok": true, "text": " ".join(lines), "effects": effects, "item_id": int(made.get("item_id", 0))}


## The quality word for q (0..1) from the act's `bands` words (four, worst first; BANDS are the cuts).
static func band_word(bands: Array, q: float) -> String:
	var zzt := Time.get_ticks_usec()
	if bands.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_brew.gd band_word:71")
	var i := 0
	zzt = LoadTrace.zz(zzt, "town_brew.gd band_word:72")
	while i < BANDS.size() and q >= BANDS[i]:
		i += 1
	zzt = LoadTrace.zz(zzt, "town_brew.gd band_word:74")
	return String(bands[mini(i, bands.size() - 1)])
