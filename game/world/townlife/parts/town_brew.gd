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
	var bw: Dictionary = act.get("brew", {}) as Dictionary
	var s: Object = lv.get(&"session") if lv != null else null
	var money := String(TownCatalog.top().get("money_word", ""))
	var fail := {"ok": false, "text": TownModel.fill(String(bw.get("failed", "")), {"money": money}), "effects": []}
	if s == null or not s.has_method(&"submit_sim_command"):
		return fail
	var slot := int(lv.get(&"local_slot"))
	var station := String(bw.get("station", ""))
	var recipe := String(bw.get("recipe", ""))
	var material := String(bw.get("material", ""))
	if not StationCraft.STATION_SPECS.has(station):
		return fail
	var rent := maxi(0, int(act.get("cost", 0)))
	var sc := StationCraft.of(s)
	var need := StationCraft.needs(station, recipe, material)
	var lines: Array[String] = []
	if String(act.get("text", "")) != "":
		lines.append(String(act["text"]))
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
	var args := {"station": station, "recipe": recipe, "material": material, "mode": String(bw.get("mode", "simple"))}
	var r: Dictionary = s.call(&"submit_sim_command", slot, &"station_craft", args) as Dictionary
	if not bool(r.get("ok", false)):
		lines.append(String(fail["text"]))
		return {"ok": false, "text": " ".join(lines), "effects": []}
	var made: Dictionary = r.get("result", {}) as Dictionary
	var bands: Array = bw.get("bands", []) as Array
	lines.append(TownModel.fill(String(bw.get("made", "")), {"item": String(made.get("display_name", "")), "worth": int(made.get("fair_cp", 0)),
		"band": band_word(bands, float(made.get("quality01", 0.0))), "rent": "%d %s" % [rent, money], "money": money}))
	var effects: Array = []
	if rent > 0:
		effects.append({"coin": -rent})  # theme-lint: ok (the town-life effect key, TOWN_LIFE.md section 3)
	effects.append_array((act.get("effects", []) as Array).duplicate(true))
	return {"ok": true, "text": " ".join(lines), "effects": effects, "item_id": int(made.get("item_id", 0))}


## The quality word for q (0..1) from the act's `bands` words (four, worst first; BANDS are the cuts).
static func band_word(bands: Array, q: float) -> String:
	if bands.is_empty():
		return ""
	var i := 0
	while i < BANDS.size() and q >= BANDS[i]:
		i += 1
	return String(bands[mini(i, bands.size() - 1)])
