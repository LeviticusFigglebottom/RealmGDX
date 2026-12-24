extends RefCounted
## The rules about lands on New Journey's rules page (schema types biome_set and weights over the biome registry), chosen by
## name: a button that says how many kinds are in, and under the row one box a land (biomes.enabled) or one list of how
## much of it (biomes.weights). Before, both were a line of JSON to type. The lands are the menu's own list
## (M6SchemaConfig.biomes_by_id): the registry's, a mod's and, with the country on, the country's own.
##
##   build(cfg, key, ktype, row_vb, holder, changed) -> {button, box, choices, line, sync}
## The boxes are made when the button is first pressed: forty of them cost nobody anything before.
## Stateless; no class_name (schema_config preloads it); no player singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")

## Fewer kinds of land than this the history will not begin with (the schema's R06_too_few_biomes).
const LEAST := 3
## How much of a land: the word's key and the weight it stands for (the schema's range is 0..10, 1 = as ever).
const SHARES: Array[Array] = [
	["new_game.land_share.none", 0.0], ["new_game.land_share.little", 0.4], ["new_game.land_share.usual", 1.0],
	["new_game.land_share.much", 2.5], ["new_game.land_share.most", 6.0],
]


## The lands to choose from, by name: [{id, name, host}]; `host` false for one that only lies over another (an oasis).
## What is under the ground is no land one walks to, so it is not listed; a rule set that names it keeps it.
static func lands(by_id: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in by_id:
		var b: Dictionary = by_id[id]
		if String(b.get("layer", "surface")) == "surface":
			out.append({"id": id, "name": String(b.get("name", id.capitalize())), "host": not bool(b.get("overlay", false))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]) < String(b["name"]))
	return out


## The ids a value of biomes.enabled stands for.
static func chosen(val: Variant, by_id: Dictionary) -> Array:
	return (val as Array).duplicate() if val is Array else by_id.keys()


## How many kinds of land a journey has: of those one can live in or walk through by themselves.
static func count(val: Variant, by_id: Dictionary) -> int:
	var on := chosen(val, by_id)
	return lands(by_id).filter(func(l: Dictionary) -> bool: return bool(l["host"]) and on.has(l["id"])).size()


## What the button says.
static func summary(ktype: String, val: Variant, by_id: Dictionary) -> String:
	if ktype == "weights":
		var n := (val as Dictionary).size() if val is Dictionary else 0
		return ScreenWords.w("new_game.lands.as_ever") if n == 0 else ScreenWords.wp("new_game.lands.changed", n)
	if not (val is Array):
		return ScreenWords.w("new_game.lands.every")
	var all := lands(by_id)
	return ScreenWords.w("new_game.lands.some", {"n": all.filter(func(l: Dictionary) -> bool: return (val as Array).has(l["id"])).size(), "all": all.size()})


## biomes.enabled after `id` is put in or taken out: "all" when nothing is left out, null when too few would be left.
static func with_land(val: Variant, id: String, on: bool, by_id: Dictionary) -> Variant:
	var now := chosen(val, by_id)
	now.erase(id)
	if on:
		now.append(id)
	if not on and count(now, by_id) < LEAST:
		return null
	if lands(by_id).all(func(l: Dictionary) -> bool: return now.has(l["id"])):
		return "all"
	now.sort()
	return now


## biomes.weights after `id` got `share`: what is as ever is not written down.
static func with_share(val: Variant, id: String, share: float) -> Dictionary:
	var now: Dictionary = (val as Dictionary).duplicate() if val is Dictionary else {}
	now.erase(id)
	if not is_equal_approx(share, 1.0):
		now[id] = share
	return now


## The share nearest a weight.
static func share_index(weight: float) -> int:
	var best := 0
	for i in SHARES.size():
		if absf(float(SHARES[i][1]) - weight) < absf(float(SHARES[best][1]) - weight):
			best = i
	return best


static func build(cfg: Object, key: String, ktype: String, row_vb: Control, holder: Control, changed: Callable) -> Dictionary:
	var by_id: Dictionary = cfg.get("biomes_by_id")
	var btn := Button.new()
	btn.name = "ChooseLands"
	btn.toggle_mode = true
	btn.custom_minimum_size = Vector2(158, 28)
	btn.add_theme_font_size_override(&"font_size", 14)
	btn.tooltip_text = ScreenWords.w("new_game.lands.choose")
	holder.add_child(btn)
	var box := VBoxContainer.new()
	box.name = "Lands"
	box.visible = false
	row_vb.add_child(box)
	var out := {"button": btn, "box": box, "choices": {}, "line": null, "busy": false}
	btn.toggled.connect(func(open: bool) -> void:
		box.visible = open
		if open and (out["choices"] as Dictionary).is_empty():
			_fill(cfg, key, ktype, by_id, out, changed)
			cfg.call("grow_text", box)
			_sync(ktype, cfg.call("get_value", key), by_id, out))
	out["sync"] = func(val: Variant) -> void: _sync(ktype, val, by_id, out)
	return out


static func _fill(cfg: Object, key: String, ktype: String, by_id: Dictionary, out: Dictionary, changed: Callable) -> void:
	var line := Label.new()
	line.name = "LandsLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override(&"font_size", 14)
	line.text = ScreenWords.w("new_game.lands.how_much" if ktype == "weights" else "new_game.lands.at_least", {"n": LEAST})
	(out["box"] as Control).add_child(line)
	out["line"] = line
	var flow := HFlowContainer.new()
	flow.name = "LandChoices"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override(&"h_separation", 14)
	(out["box"] as Control).add_child(flow)
	for l: Dictionary in lands(by_id):
		var id := String(l["id"])
		if ktype == "weights":
			var pair := HBoxContainer.new()
			pair.add_theme_constant_override(&"separation", 6)
			var nm := Label.new()
			nm.text = String(l["name"])
			nm.add_theme_font_size_override(&"font_size", 14)
			pair.add_child(nm)
			var ob := OptionButton.new()
			ob.name = "Land_" + id
			ob.add_theme_font_size_override(&"font_size", 14)
			for s: Array in SHARES:
				ob.add_item(ScreenWords.w(String(s[0])))
			(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", ob)
			ob.item_selected.connect(func(i: int) -> void:
				if not bool(out["busy"]):
					cfg.call("set_knob", key, with_share(cfg.call("get_value", key), id, float(SHARES[i][1])), true)
					changed.call())
			pair.add_child(ob)
			flow.add_child(pair)
			(out["choices"] as Dictionary)[id] = ob
		else:
			var cb := CheckBox.new()
			cb.name = "Land_" + id
			cb.text = String(l["name"])
			cb.add_theme_font_size_override(&"font_size", 14)
			cb.toggled.connect(func(on: bool) -> void:
				if bool(out["busy"]):
					return
				var now: Variant = with_land(cfg.call("get_value", key), id, on, by_id)
				if now == null:
					cb.set_pressed_no_signal(true)
					line.text = ScreenWords.w("new_game.lands.too_few", {"n": LEAST, "land": String(l["name"])})
					return
				line.text = ScreenWords.w("new_game.lands.at_least", {"n": LEAST})
				cfg.call("set_knob", key, now, true)
				changed.call())
			flow.add_child(cb)
			(out["choices"] as Dictionary)[id] = cb


static func _sync(ktype: String, val: Variant, by_id: Dictionary, out: Dictionary) -> void:
	out["busy"] = true
	(out["button"] as Button).text = summary(ktype, val, by_id)
	var on := chosen(val, by_id) if ktype != "weights" else []
	for id: String in out["choices"]:
		var c: Control = out["choices"][id]
		if c is CheckBox:
			(c as CheckBox).set_pressed_no_signal(on.has(id))
		else:
			(c as OptionButton).select(share_index(float((val as Dictionary).get(id, 1.0)) if val is Dictionary else 1.0))
	out["busy"] = false
