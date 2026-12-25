class_name PrehistoricThemePack
extends RefCounted
## Loader & helper for the Prehistoric Second-Theme Pack (`game/themes/prehistoric/`).
## Reads the theme's manifest `data/themes/prehistoric/theme.json`, registers into `ThemeRegistry`
## and `ThemeOpRegistry`, and constructs its validated `UiSkin` Theme resource (WCAG >= 4.5:1).

const PACK_ID := "prehistoric"
const DATA_PATH := "themes/prehistoric/theme.json"   # relative to the data root (DataRoot)


static func load_manifest() -> Dictionary:
	var raw: Variant = DataRoot.load_json(DATA_PATH)
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


static func register_into(registry: ThemeRegistry, op_registry: ThemeOpRegistry = null) -> Dictionary:
	var reg_res := registry.load_pack_from_file(DATA_PATH)
	if not bool(reg_res.get("ok", false)):
		return reg_res
	var pack := registry.get_pack(PACK_ID)
	var ops_res := {"ok": true, "registered": []}
	if op_registry != null:
		ops_res = op_registry.register_pack_module(pack)
	return {
		"ok": bool(reg_res.get("ok", false)) and bool(ops_res.get("ok", false)),
		"id": PACK_ID,
		"registry_hash": String(reg_res.get("registry_hash", "")),
		"registered_ops": ops_res.get("registered", []),
		"pack": pack,
	}


static func get_ui_skin_spec() -> Dictionary:
	var m := load_manifest()
	return (m.get("ui_skin", {}) as Dictionary).duplicate(true)


static func validate_ui_skin(viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	return UiSkin.validate_skin_spec(get_ui_skin_spec(), viewport_h, text_scale)


static func build_ui_theme(text_scale: float = 1.0, viewport_h: int = 1080) -> Theme:
	return UiSkin.build_theme_from_spec(get_ui_skin_spec(), text_scale, viewport_h)
