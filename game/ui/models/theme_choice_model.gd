class_name ThemeChoiceModel
extends UiPanelModel
## M10 theme selector, headless (Track 3b): the packs a New World can be built in (ThemeRegistry), one card each,
## with the pending choice and whether the pack passes the registry's own validation. Choosing only marks the
## pending pack; apply() switches the registry, so a panel can show the change before it takes effect.
##
## No theme id is written in this file: the default comes from DataPacks.DEFAULT_THEME and the list from the
## registry, so a new pack shows up without a code change (theme lint: no branch on a theme id).

var registry: ThemeRegistry = null
var pending := ""


func _init(p_registry: ThemeRegistry = null, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_slot, p_strings)
	registry = p_registry if p_registry != null else build_registry()
	pending = registry.get_active_theme_id()
	if pending == "" and registry.has_pack(DataPacks.DEFAULT_THEME):
		pending = DataPacks.DEFAULT_THEME


## The registry the game builds (the same packs WorldHudOrchestrator registers): the default pack, then every
## script pack that can register itself.
static func build_registry() -> ThemeRegistry:
	var reg := ThemeRegistry.new()
	var fpack := FantasyThemeAdapter.build_pack()
	if not fpack.is_empty():
		reg.register_pack(fpack)
	PrehistoricThemePack.register_into(reg)
	var sp_path := "res://themes/steampunk/steampunk_pack.gd"
	if ResourceLoader.exists(sp_path):
		var sp: Variant = ResourceLoader.load(sp_path)
		if sp is Script and (sp as Script).has_method(&"register_into"):
			(sp as Script).call(&"register_into", reg)
	if reg.has_pack(DataPacks.DEFAULT_THEME):
		reg.switch_theme(DataPacks.DEFAULT_THEME)
	return reg


func choose(pack_id: String) -> bool:
	var pid := pack_id.strip_edges().to_lower()
	if not registry.has_pack(pid):
		return false
	pending = pid
	return true


## One card per pack, sorted by id: {id, title, lines, status, enabled, selected, active, skin, exchange}.
func cards() -> Array:
	var out: Array = []
	var active := registry.get_active_theme_id()
	for pid: String in registry.list_pack_ids():
		var pack := registry.get_pack(pid)
		var check := registry.validate_pack(pack)
		var valid := bool(check.get("ok", false))
		var skin: Dictionary = pack.get("ui_skin", {}) if pack.get("ui_skin") is Dictionary else {}
		var cur: Dictionary = pack.get("currency", {}) if pack.get("currency") is Dictionary else {}
		var exchange := String(cur.get("mode", "coin"))  # theme-lint: ok (pack currency.mode token)
		var lines: Array = []
		var blurb_key := "theme.blurb.%s" % pid
		if strings.has_key(blurb_key):
			lines.append(t(blurb_key))
		lines.append(t("theme.exchange.%s" % exchange) if strings.has_key("theme.exchange.%s" % exchange) else t("theme.exchange.other"))
		var st := status("ready", "theme.ready")
		if not valid:
			st = status("blocked", "theme.incomplete")
		elif pid == pending and pid != active:
			st = status("caution", "theme.pending")
		elif pid == active:
			st = status("active", "theme.in_use")
		var c := card("theme.%s" % pid, String(pack.get("name", pid.capitalize())), lines, st, valid,
			"" if valid else t("theme.incomplete"))
		c["pack_id"] = pid
		c["selected"] = pid == pending
		c["active"] = pid == active
		c["skin"] = String(skin.get("id", "neutral"))
		c["exchange"] = exchange
		out.append(c)
	return out


## Switches the registry to the pending pack. {ok, theme, message}.
func apply() -> Dictionary:
	if not registry.has_pack(pending):
		return {"ok": false, "theme": registry.get_active_theme_id(), "message": t("error.action.not_found")}
	var r := registry.switch_theme(pending)
	var ok := bool(r.get("ok", registry.get_active_theme_id() == pending))
	return {"ok": ok, "theme": registry.get_active_theme_id(),
		"message": t("theme.applied", {"name": String(registry.get_pack(pending).get("name", pending))}) if ok
			else String(error_message(String(r.get("error", "generic")))["text"])}
