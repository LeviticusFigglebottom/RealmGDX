class_name SessionCardsModel
extends UiPanelModel
## A panel model that reads a live ValleySession (duck-typed: purse, submit_sim_command) for one player slot and
## acts only through ValleySession.submit_sim_command, so every verb goes over the CommandBus with this slot's
## sequence and the one purse (ValleyPurse) is reconciled after it. CivicCardsModel (M7), WarSeaCardsModel (M8)
## and LivelihoodHudModel (M11) build on it.

var session: Object = null


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_slot, p_strings)
	session = p_session


# ------------------------------------------------------------------ purse

func coin() -> int:
	if session == null:
		return 0
	var p: Variant = session.get(&"purse")  # theme-lint: ok (ValleySession field name)
	if p is ValleyPurse:
		return (p as ValleyPurse).coin(player_slot)
	return 0


func purse_line() -> String:
	return t("card.funds", {"amount": coin()})


## {cost, coin, after, affordable, text}: what a price does to this slot's purse.
func price_preview(cost: int) -> Dictionary:
	var c := coin()
	var ok := cost <= c
	return {
		"cost": cost,
		"funds": c,
		"after": c - cost,
		"affordable": ok,
		"text": t("card.price", {"cost": cost, "after": c - cost}) if ok else t("card.price_short", {"cost": cost, "short": cost - c}),
	}


# ------------------------------------------------------------------ acting

## Sends `op` for this slot over the CommandBus. The message is in the player's words.
func submit(op: String, args: Dictionary = {}) -> Dictionary:
	if session == null or not session.has_method(&"submit_sim_command"):
		return {"ok": false, "message": t("error.action.not_ready"), "error": error_message("not initialized")}
	var before := coin()
	var r: Dictionary = session.call(&"submit_sim_command", player_slot, StringName(op), args)
	var after := coin()
	var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
	var ok := bool(r.get("ok", false))
	var raw := String(r.get("error", ""))
	if raw == "" and not ok:
		raw = String(res.get("reason", res.get("error", "generic")))
	var msg := ""
	var err := {}
	if ok:
		var key := "card.done.%s" % op
		msg = t(key, {"amount": after}) if strings.has_key(key) else t("card.done.generic")
	else:
		err = error_message(raw)
		msg = String(err["text"])
	return {"ok": ok, "message": msg, "funds_before": before, "funds_after": after, "funds_delta": after - before,
		"error": err, "result": res}
