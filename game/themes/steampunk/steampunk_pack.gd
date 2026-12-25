class_name SteampunkPack
extends RefCounted
## One-call loader, UiSkin builder, and Accessibility/CVD audit entrypoint for the
## Post-M14 Steampunk Theme Pack #3 (`game/themes/steampunk/`).
## Registers cleanly alongside `fantasy` and `prehistoric` in `ThemeRegistry` & `ThemeOpRegistry`
## with ZERO core edits and ZERO cross-theme collisions.

const PACK_ID := "steampunk"
const DATA_PATH := "res://themes/steampunk/data/steampunk_theme.json"
const AccessibilityVerifierT := preload("res://polish/accessibility_verifier.gd")


static func load_manifest() -> Dictionary:
	var raw: Variant = DataRoot.load_json(DATA_PATH)
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


## Primary one-call entrypoint registering the Steampunk pack + all Steampunk voxel ops.
static func register(registry: ThemeRegistry, op_registry: ThemeOpRegistry = null) -> Dictionary:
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
		"registry_hash_u64": int(reg_res.get("registry_hash_u64", 0)),
		"registered_ops": ops_res.get("registered", []),
		"pack": pack,
	}


## Symmetry alias matching PrehistoricThemePack.register_into().
static func register_into(registry: ThemeRegistry, op_registry: ThemeOpRegistry = null) -> Dictionary:
	return register(registry, op_registry)


static func get_ui_skin_spec() -> Dictionary:
	var m := load_manifest()
	var spec: Dictionary = (m.get("ui_skin", {}) as Dictionary).duplicate(true)
	spec["source"] = "steampunk_pack"
	return spec


static func validate_ui_skin(viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	return UiSkin.validate_skin_spec(get_ui_skin_spec(), viewport_h, text_scale)


static func build_ui_theme(text_scale: float = 1.0, viewport_h: int = 1080) -> Theme:
	return UiSkin.build_theme_from_spec(get_ui_skin_spec(), text_scale, viewport_h)


## CVD-safe Steam Telemetry semantic indicator group (distinct shape symbols + WCAG AA/CVD contrast).
static func telemetry_semantic_group() -> Dictionary:
	return {
		"id": "steampunk_pressure_states",
		"label": "Steam Boiler & Gauge Telemetry States",
		"bg_hex": "#181512",
		"min_contrast": AccessibilityVerifierT.WCAG_AA_TEXT,
		"items": [
			{"id": "cold_idle", "label": "IDLE", "symbol": "○", "hex": "#a8c6dc"},
			{"id": "nominal", "label": "NOMINAL", "symbol": "●", "hex": "#8fd4a4"},
			{"id": "venting", "label": "VENTING", "symbol": "▲", "hex": "#f2cc64"},
			{"id": "blowback", "label": "BLOWBACK", "symbol": "!", "hex": "#ff8d72"},
		],
	}


## Full WCAG AAA + Machado (2009) CVD accessibility verification for the Steampunk skin & telemetry.
static func audit_accessibility(viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var skin_audit := AccessibilityVerifierT.audit_skin_spec(get_ui_skin_spec(), viewport_h, text_scale)
	var sem_audit := AccessibilityVerifierT.audit_semantic_group(telemetry_semantic_group())
	var aaa_ok := bool(skin_audit.get("body_aaa", false)) and float(skin_audit.get("body_contrast", 0.0)) >= AccessibilityVerifierT.WCAG_AAA_TEXT
	var cvd_aaa_ok := float(skin_audit.get("min_cvd_body", 0.0)) >= AccessibilityVerifierT.WCAG_AAA_TEXT
	var zero_advisories := (skin_audit.get("advisories", []) as Array).is_empty()
	return {
		"ok": bool(skin_audit.get("ok", false)) and bool(sem_audit.get("ok", false)) and aaa_ok and cvd_aaa_ok,
		"aaa_body": aaa_ok,
		"aaa_cvd_body": cvd_aaa_ok,
		"zero_advisories": zero_advisories,
		"skin": skin_audit,
		"telemetry_semantics": sem_audit,
	}
