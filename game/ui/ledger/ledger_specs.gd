extends RefCounted
## The pages of the Realm Ledger: which panel model each page draws, under which headings, and which of the model's
## own verbs sit on which cards. Pure data plus small Callables over the model; every verb goes through the model
## (and so over the CommandBus), never into a simulation. Every word is a G-35 key (game/ui/strings/en_ui.json).
##
## A page spec: {id, chapter, title, subtitle, material, model: String (class key for make_model), sections: [...]}.
## A section: {heading, cards: Callable(model) -> Array | Dictionary, verbs: [verb], dyn_verbs?: Callable(model, card)
## -> [{id, label, call}], empty?, limit?}. A verb: {id, text, call: Callable(model, card) -> Variant, when?:
## Callable(card) -> bool, enabled_when?: Callable(card) -> bool, always?: bool}.
##
## Stateless; no player singletons, no RNG. Lists are walked in their models' own order (sorted keys where a model
## hands a Dictionary), so two players see the same page for the same state.

const SpellComposerModelT := preload("res://ui/models/spell_composer_model.gd")
const CivicCardsModelT := preload("res://ui/models/civic_cards_model.gd")
const WarSeaCardsModelT := preload("res://ui/models/war_sea_cards_model.gd")
const LivelihoodHudModelT := preload("res://ui/models/livelihood_hud_model.gd")
const ThemeChoiceModelT := preload("res://ui/models/theme_choice_model.gd")
const NewJourneyModelT := preload("res://ui/models/new_journey_model.gd")
const CharacterInventoryModelT := preload("res://ui/models/character_inventory_model.gd")
const JournalChronicleModelT := preload("res://ui/models/journal_chronicle_model.gd")
const MarketTradeModelT := preload("res://ui/models/market_trade_model.gd")
const AtlasTravelModelT := preload("res://ui/models/atlas_travel_model.gd")
const WarBandModelT := preload("res://ui/models/war_band_model.gd")
const CompanionPartyModelT := preload("res://ui/models/companion_party_model.gd")
const LawCrimeModelT := preload("res://ui/models/law_crime_model.gd")
const CampGatherModelT := preload("res://ui/models/camp_gather_model.gd")
const ElectionCampaignModelT := preload("res://ui/models/election_campaign_model.gd")
const SiteDungeonModelT := preload("res://ui/models/site_dungeon_model.gd")
const InstitutionsRealmModelT := preload("res://ui/models/institutions_realm_model.gd")
const RealmEnterpriseModelT := preload("res://ui/models/realm_enterprise_model.gd")
const RealmCivicMartialModelT := preload("res://ui/models/realm_civic_martial_model.gd")
const RealmArtisansModelT := preload("res://ui/models/realm_artisans_model.gd")
const RealmAgrarianModelT := preload("res://ui/models/realm_agrarian_model.gd")
const RealmCourtSpectacleModelT := preload("res://ui/models/realm_court_spectacle_model.gd")
const WorldCodexPanelModelT := preload("res://ui/models/world_codex_panel_model.gd")

## Chapters (the window's tabs) in order, and the pages of each in order. The order never changes with the skin.
## The UI kit's realm materials (game/ui/kit/ui_art.gd): written records, worked goods and arms, courts and menus.
const MAT_WRITTEN := "manuscript"
const MAT_WORKED := "forge_iron"  # theme-lint: ok (UI realm material id, ui_art.gd)
const MAT_REGAL := "menu_gilt"

const CHAPTERS: Array[StringName] = [&"journey", &"livelihood", &"arms", &"law", &"houses"]
const CHAPTER_PAGES := {
	&"journey": [&"new_journey", &"theme_choice", &"character", &"journal", &"codex", &"atlas", &"site_dungeons"],
	&"livelihood": [&"market", &"needs", &"camp"],
	&"arms": [&"spells", &"war_band", &"companions"],
	&"law": [&"law", &"civic", &"war_sea", &"election"],
	&"houses": [&"institutions", &"enterprise", &"civic_martial", &"artisans", &"agrarian", &"court_spectacle"],
}


static func page_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for ch: StringName in CHAPTERS:
		for pid: StringName in CHAPTER_PAGES[ch]:
			out.append(pid)
	return out


static func chapter_of(page_id: StringName) -> StringName:
	for ch: StringName in CHAPTERS:
		if page_id in (CHAPTER_PAGES[ch] as Array):
			return ch
	return &""


## The model a page draws, for one slot. ctx: {session, slot, strings}. Null when the page cannot be bound.
static func make_model(page_id: StringName, ctx: Dictionary) -> Object:
	var s: Object = ctx.get("session")
	var slot := int(ctx.get("slot", 0))
	var st: UiStrings = ctx.get("strings")
	match page_id:
		&"new_journey":
			return NewJourneyModelT.new(slot, st, ctx.get("key_words", {}))
		&"theme_choice":
			return ThemeChoiceModelT.new(ctx.get("theme_registry"), slot, st)
		&"spells":
			var bridge: Variant = s.get(&"m9_spell_bridge") if s != null else null
			return SpellComposerModelT.new(bridge as ValleyM9SpellBridge, slot, st)
	if s == null:
		return null
	match page_id:
		&"character": return CharacterInventoryModelT.new(s, slot, st)
		&"journal": return JournalChronicleModelT.new(s, slot, st)
		&"codex": return WorldCodexPanelModelT.new(s, slot, st)
		&"atlas": return AtlasTravelModelT.new(s, slot, st)
		&"site_dungeons": return SiteDungeonModelT.new(s, slot, st)
		&"market": return MarketTradeModelT.new(s, slot, st)
		&"needs": return LivelihoodHudModelT.new(s, slot, st)
		&"camp": return CampGatherModelT.new(s, slot, st)
		&"war_band": return WarBandModelT.new(s, slot, st)
		&"companions": return CompanionPartyModelT.new(s, slot, st)
		&"law": return LawCrimeModelT.new(s, slot, st)
		&"civic": return CivicCardsModelT.new(s, slot, st)
		&"war_sea": return WarSeaCardsModelT.new(s, slot, st)
		&"election": return ElectionCampaignModelT.new(s, slot, st)
		&"institutions": return InstitutionsRealmModelT.new(s, slot, st)
		&"enterprise": return RealmEnterpriseModelT.new(s, slot, st)
		&"civic_martial": return RealmCivicMartialModelT.new(s, slot, st)
		&"artisans": return RealmArtisansModelT.new(s, slot, st)
		&"agrarian": return RealmAgrarianModelT.new(s, slot, st)
		&"court_spectacle": return RealmCourtSpectacleModelT.new(s, slot, st)
	return null


static func spec(page_id: StringName) -> Dictionary:
	match page_id:
		&"new_journey": return _new_journey()
		&"theme_choice": return _theme_choice()
		&"character": return _character()
		&"journal": return _journal()
		&"codex": return _codex()
		&"atlas": return _atlas()
		&"site_dungeons": return _site_dungeons()
		&"market": return _market()
		&"needs": return _needs()
		&"camp": return _camp()
		&"spells": return _spells()
		&"war_band": return _war_band()
		&"companions": return _companions()
		&"law": return _law()
		&"civic": return _civic()
		&"war_sea": return _war_sea()
		&"election": return _election()
		&"institutions": return _hub(&"institutions", "institutions", "institution_id", [], "regal")
		&"enterprise": return _hub(&"enterprise", "enterprise", "enterprise_id", [], "regal")
		&"civic_martial": return _hub(&"civic_martial", "civic_martial", "system_id", ["martial", "civic", "frontier"], "regal")
		&"artisans": return _hub(&"artisans", "artisans", "artisan_id", ["metalwork", "kiln_glass", "fine_arts", "workshop_wares"], "worked")
		&"agrarian": return _hub(&"agrarian", "agrarian", "agrarian_id", ["land_works", "harvest_ferment", "estate_provisions"], "worked")
		&"court_spectacle": return _hub(&"court_spectacle", "court_spectacle", "spectacle_id", ["court_luxury", "sanctuary_retreat", "fauna_pageant"], "regal")
	return {}


# ------------------------------------------------------------------ helpers

static func _page(id: StringName, material: String, sections: Array) -> Dictionary:
	return {"id": id, "chapter": chapter_of(id), "title": "ledger.page.%s.title" % id,
		"subtitle": "ledger.page.%s.subtitle" % id, "material": material, "sections": sections}


static func _sec(heading: String, cards: Callable, verbs: Array = [], extra: Dictionary = {}) -> Dictionary:
	var s := {"heading": heading, "cards": cards, "verbs": verbs, "empty": "ledger.empty.generic"}
	s.merge(extra, true)
	return s


static func _verb(id: String, call: Callable, when: Variant = null, extra: Dictionary = {}) -> Dictionary:
	var v := {"id": id, "text": "ledger.verb.%s" % id, "call": call}
	if when is Callable:
		v["when"] = when
	v.merge(extra, true)
	return v


## True when a card's `actions` list holds `op`.
static func _has_op(c: Dictionary, op: String) -> bool:
	var a: Variant = c.get("actions")
	return a is Array and (a as Array).has(op)


## A choice drawn as a card: a name, a word for whether it is the one chosen, and its lines.
static func _choice(m: UiPanelModel, id: String, title: String, chosen: bool, lines: Array = []) -> Dictionary:
	var c := m.card(id, title, lines, m.status("active", "ledger.status.chosen") if chosen else m.status("idle", "ledger.status.not_chosen"), true)
	c["chosen"] = chosen
	return c


# ------------------------------------------------------------------ journey

static func _new_journey() -> Dictionary:
	return _page(&"new_journey", MAT_REGAL, [
		_sec("ledger.section.new_journey.disciplines", func(m): return m.discipline_cards(), [
			_verb("choose", func(m, c): return m.choose(String(c.get("discipline", ""))), func(c): return not bool(c.get("selected", false))),
		]),
		_sec("ledger.section.new_journey.first_evening", func(m): return m.tutorial_card(), [
			_verb("hide_guidance", func(m, _c): m.silence(); return true),
		], {"empty": "ledger.empty.new_journey.first_evening"}),
	])


static func _theme_choice() -> Dictionary:
	return _page(&"theme_choice", MAT_REGAL, [
		_sec("ledger.section.theme_choice.packs", func(m): return m.cards(), [
			_verb("choose", func(m, c): return m.choose(String(c.get("pack_id", ""))), func(c): return not bool(c.get("selected", false))),
			_verb("apply_theme", func(m, _c): return m.apply(), func(c): return bool(c.get("selected", false)) and not bool(c.get("active", false))),
		]),
	])


static func _character() -> Dictionary:
	return _page(&"character", MAT_WORKED, [
		_sec("ledger.section.character.summary", func(m): return m.summary_card()),
		_sec("ledger.section.character.worn", func(m): return m.equipment_cards(), [
			_verb("unequip", func(m, c): return m.unequip(String(c.get("equip_slot", "")))),
			_verb("repair", func(m, c): return m.repair(int(c.get("item_id", 0))), func(c): return bool(c.get("can_repair", false))),
		], {"empty": "ledger.empty.character.worn"}),
		_sec("ledger.section.character.pack", func(m): return m.pack_cards(), [
			_verb("equip", func(m, c): return m.equip(int(c.get("item_id", 0)))),
			_verb("repair", func(m, c): return m.repair(int(c.get("item_id", 0))), func(c): return bool(c.get("can_repair", false))),
		], {"empty": "ledger.empty.character.pack"}),
		_sec("ledger.section.character.skills", func(m): return m.skill_cards()),
	])


static func _journal() -> Dictionary:
	return _page(&"journal", MAT_WRITTEN, [
		_sec("ledger.section.journal.orientation", func(m): return m.orientation_card(), [], {"empty": "ledger.empty.journal.orientation"}),
		_sec("ledger.section.journal.quests", func(m): return m.active_quest_cards(), [], {"empty": "ledger.empty.journal.quests"}),
		_sec("ledger.section.journal.notices", func(m): return m.notice_board_cards(12), [
			_verb("accept_quest", func(m, c): return m.accept_quest(String(c.get("quest_id", ""))), func(c): return _has_op(c, "accept_quest")),
		], {"empty": "ledger.empty.journal.notices"}),
		_sec("ledger.section.journal.news", func(m): return m.news_cards(8), [], {"empty": "ledger.empty.journal.news"}),
		_sec("ledger.section.journal.entries", func(m): return m.journal_cards(12), [], {"empty": "ledger.empty.journal.entries"}),
	])


## The World Codex as a ledger page (G-47, release-reachable): how much of the realm is known, chapter by chapter,
## and the entries you have marked or met, through WorldCodexPanelModel. The full illustrated codex opens from the
## title's World Codex link and the hub window's World Codex button.
static func _codex() -> Dictionary:
	return _page(&"codex", MAT_WRITTEN, [
		_sec("ledger.section.codex.summary", func(m): return m.summary_card(), [
			_verb("bring_up_to_date", func(m, _c): return m.sync_chronicle(), null, {"always": true}),
		]),
		_sec("ledger.section.codex.chapters", func(m): return m.chapter_cards(), [], {"empty": "ledger.empty.codex.chapters"}),
		_sec("ledger.section.codex.marked", func(m): return m.entry_cards("", "", true, 12), [
			_verb("unmark", func(m, c): return m.toggle_bookmark(String(c.get("entry_id", "")))),
		], {"empty": "ledger.empty.codex.marked"}),
		_sec("ledger.section.codex.known", func(m): return _known_entries(m), [
			_verb("mark", func(m, c): return m.toggle_bookmark(String(c.get("entry_id", ""))), func(c): return not bool(c.get("bookmarked", false))),
		], {"empty": "ledger.empty.codex.known"}),
	])


## Entries this slot has met (discovered), newest model order, at most twelve.
static func _known_entries(m: Object) -> Array:
	var out: Array = []
	for c_v: Variant in m.entry_cards("", "", false, 64):
		var c: Dictionary = c_v
		if bool(c.get("discovered", false)):
			out.append(c)
			if out.size() >= 12:
				break
	return out


static func _atlas() -> Dictionary:
	return _page(&"atlas", MAT_WRITTEN, [
		_sec("ledger.section.atlas.places", func(m): return m.settlement_cards("trot", 16), [
			_verb("travel", func(m, c): return m.travel(int(c.get("settlement_id", 0))), func(c): return not bool(c.get("here", false))),
		], {"empty": "ledger.empty.atlas.places"}),
		_sec("ledger.section.atlas.trips", func(m): return m.recent_trips(), [], {"empty": "ledger.empty.atlas.trips"}),
	])


static func _site_dungeons() -> Dictionary:
	return _page(&"site_dungeons", MAT_WORKED, [
		_sec("ledger.section.site_dungeons.sites", func(m): return m.site_cards(16), [
			_verb("take_errand", func(m, c): return m.take_errand(String(c.get("site_id", ""))), func(c): return String(c.get("stage", "")) == ""),
		], {"empty": "ledger.empty.site_dungeons.sites"}),
	])


# ------------------------------------------------------------------ livelihood

static func _market() -> Dictionary:
	return _page(&"market", MAT_WORKED, [
		_sec("ledger.section.market.summary", func(m): return m.market_summary_card(), [
			_verb("rent_room", func(m, _c): return m.rent_room(), null, {"always": true}),
			_verb("work_shift", func(m, c): return m.work_shift(_first_workplace(c)), null, {"always": true}),
		]),
		_sec("ledger.section.market.goods", func(m): return m.good_cards(), [
			_verb("buy", func(m, c): return m.buy(String(c.get("good", ""))), func(c): return _has_op(c, "buy"), {"enabled_when": func(c): return bool(c.get("can_buy", false))}),
			_verb("sell", func(m, c): return m.sell(String(c.get("good", ""))), func(c): return _has_op(c, "sell"), {"enabled_when": func(c): return bool(c.get("can_sell", false))}),
		], {"empty": "ledger.empty.market.goods"}),
	])


static func _first_workplace(c: Dictionary) -> String:
	var w: Variant = c.get("workplaces", [])
	if w is Array and not (w as Array).is_empty() and (w as Array)[0] is Dictionary:
		return String(((w as Array)[0] as Dictionary).get("workplace_id", "farmstead"))
	return "farmstead"


static func _needs() -> Dictionary:
	return _page(&"needs", MAT_WRITTEN, [
		_sec("ledger.section.needs.body", func(m): return _need_cards(m), [], {"empty": "ledger.empty.needs.body"}),
		_sec("ledger.section.needs.illness", func(m): return m.illness_cards(), [
			_verb("cure", func(m, c): return m.submit("cure_disease", {"remedy_id": String((c.get("remedies", [""]) as Array)[0]), "disease_id": c.get("disease_id")}),
				func(c): return c.get("remedies") is Array and not (c.get("remedies") as Array).is_empty()),
		], {"empty": "ledger.empty.needs.illness"}),
		_sec("ledger.section.needs.livelihood", func(m): return m.livelihood_card()),
	])


## The needs bars (LivelihoodHudModel.needs_hud) as cards: name, how full in words and numbers, the band's status.
static func _need_cards(m: Object) -> Array:
	var hud: Dictionary = m.needs_hud()
	var out: Array = []
	for b_v: Variant in hud.get("bars", []):
		var b: Dictionary = b_v
		var st: Dictionary = b.get("status", {}) if b.get("status") is Dictionary else (m as UiPanelModel).status("info")
		out.append((m as UiPanelModel).card("need.%s" % String(b.get("id", "")), String(b.get("label", "")),
			[(m as UiPanelModel).t("ledger.line.need_fill", {"pct": int(round(float(b.get("fill", 0.0))))})], st, true))
	return out


static func _camp() -> Dictionary:
	return _page(&"camp", MAT_WORKED, [
		_sec("ledger.section.camp.camp", func(m): return m.camp_summary_card(), [
			_verb("sharpen", func(m, _c): return m.sharpen_gear(), func(c): return c.has("whetstone_uses")),
			_verb("keep_watch", func(m, _c): return m.run_night_watches(), func(c): return bool(c.get("shelter_pitched", false))),
		]),
		_sec("ledger.section.camp.shelters", func(m): return m.shelter_cards(), [
			_verb("pitch", func(m, c): return m.deploy_camp(String(c.get("shelter_tier", "bivouac_lean_to"))), func(c): return not bool(c.get("pitched", false))),
		]),
		_sec("ledger.section.camp.recipes", func(m): return m.recipe_cards(), [
			_verb("cook", func(m, c): return m.cook_meal(String(c.get("recipe_id", "")))),
		], {"empty": "ledger.empty.camp.recipes"}),
		_sec("ledger.section.camp.gathering", func(m): return m.gather_ledger_card(), [
			_verb("forage", func(m, _c): return m.forage(), null, {"always": true}),
			_verb("mine", func(m, _c): return m.mine(), null, {"always": true}),
			_verb("hunt", func(m, _c): return m.hunt(), null, {"always": true}),
		]),
	])


# ------------------------------------------------------------------ arms

static func _spells() -> Dictionary:
	return _page(&"spells", MAT_WORKED, [
		_sec("ledger.section.spells.preview", func(m): return m.preview(), [
			_verb("inscribe", func(m, _c): return m.commit()),
		]),
		_sec("ledger.section.spells.schools", func(m): return _spell_choices(m, "school"), [
			_verb("choose", func(m, c): return m.set_school(String(c.get("choice", ""))), func(c): return not bool(c.get("chosen", false))),
		]),
		_sec("ledger.section.spells.forms", func(m): return _spell_choices(m, "form"), [
			_verb("choose", func(m, c): return m.set_form(String(c.get("choice", ""))), func(c): return not bool(c.get("chosen", false))),
		]),
		_sec("ledger.section.spells.reagents", func(m): return _spell_choices(m, "reagent"), [
			_verb("bind_reagent", func(m, c): return m.set_reagent(String(c.get("choice", ""))), func(c): return not bool(c.get("chosen", false))),
			_verb("unbind_reagent", func(m, _c): return m.set_reagent(""), func(c): return bool(c.get("chosen", false))),
		], {"empty": "ledger.empty.spells.reagents"}),
		_sec("ledger.section.spells.known", func(m): return _spell_choices(m, "known"), [
			_verb("ready_spell", func(m, c): return m.select_entry(int(c.get("choice", 0))), func(c): return not bool(c.get("chosen", false))),
		], {"empty": "ledger.empty.spells.known"}),
	])


static func _spell_choices(m: Object, kind: String) -> Array:
	var sm := m as SpellComposerModelT
	var out: Array = []
	match kind:
		"school":
			for id: String in sm.schools():
				var c := _choice(sm, "spell.school.%s" % id, sm.school_name(id), sm.school == id)
				c["choice"] = id
				out.append(c)
		"form":
			for id: String in sm.forms():
				var c := _choice(sm, "spell.form.%s" % id, sm.form_name(id), sm.form == id)
				c["choice"] = id
				out.append(c)
		"reagent":
			for r_v: Variant in sm.reagent_options():
				var r: Dictionary = r_v
				var c := _choice(sm, "spell.reagent.%s" % String(r.get("tag", "")), String(r.get("name", "")), bool(r.get("selected", false)))
				c["choice"] = String(r.get("tag", ""))
				out.append(c)
		"known":
			for e_v: Variant in sm.book():  # theme-lint: ok (SpellComposerModel API name)
				var e: Dictionary = e_v
				var law: Dictionary = e.get("law", {}) if e.get("law") is Dictionary else {}
				var lines: Array = [sm.t("ledger.line.will_cost", {"cost": int(e.get("will_cost", 0))})]
				if String(law.get("text", "")) != "":
					lines.append(String(law["text"]))
				var c := _choice(sm, "spell.known.%d" % int(e.get("index", 0)), String(e.get("title", "")), bool(e.get("selected", false)), lines)
				c["choice"] = int(e.get("index", 0))
				out.append(c)
	return out


static func _war_band() -> Dictionary:
	return _page(&"war_band", MAT_WORKED, [
		_sec("ledger.section.war_band.summary", func(m): return m.summary_card(), [
			_verb("muster", func(m, _c): return m.muster(), null, {"always": true}),
		]),
		_sec("ledger.section.war_band.orders", func(m): return m.order_cards(), [
			_verb("shout", func(m, c): return m.shout(String(c.get("order", ""))), func(c): return not bool(c.get("selected", false))),
		]),
		_sec("ledger.section.war_band.members", func(m): return m.member_cards(), [
			_verb("dismiss", func(m, c): return m.dismiss(String(c.get("member_id", "")))),
		], {"empty": "ledger.empty.war_band.members"}),
		_sec("ledger.section.war_band.hire", func(m): return m.hire_cards(), [
			_verb("hire", func(m, c): return m.hire(String(c.get("kind", "")))),
		]),
	])


static func _companions() -> Dictionary:
	return _page(&"companions", MAT_WRITTEN, [
		_sec("ledger.section.companions.summary", func(m): return m.summary_card(), [
			_verb("order_follow", func(m, _c): return m.order("follow"), func(c): return int(c.get("count", 0)) > 0, {"always": true}),
			_verb("order_hold", func(m, _c): return m.order("hold"), func(c): return int(c.get("count", 0)) > 0, {"always": true}),
		]),
		_sec("ledger.section.companions.party", func(m): return m.party_cards(), [
			_verb("dismiss", func(m, c): return m.dismiss(String(c.get("companion_id", "")))),
		], {"empty": "ledger.empty.companions.party"}),
		_sec("ledger.section.companions.recruits", func(m): return m.recruit_cards(), [
			_verb("recruit", func(m, c): return m.recruit(String(c.get("companion_id", "")))),
		], {"empty": "ledger.empty.companions.recruits"}),
	])


# ------------------------------------------------------------------ law and court

static func _law() -> Dictionary:
	return _page(&"law", MAT_WRITTEN, [
		_sec("ledger.section.law.standing", func(m): return m.standing_card(), [
			_verb("pay_bounty", func(m, _c): return m.pay_bounty(), func(c): return int(c.get("bounty_cp", 0)) > 0, {"always": true}),
			_verb("stand_trial", func(m, _c): return m.begin_trial(), func(c): return int(c.get("active_charges", 0)) > 0 and not bool(c.get("has_active_trial", false)), {"always": true}),
			_verb("clear_disguise", func(m, _c): return m.clear_disguise(), null, {"always": true}),
		]),
		_sec("ledger.section.law.charges", func(m): return m.charge_cards(), [], {"empty": "ledger.empty.law.charges"}),
		_sec("ledger.section.law.trial", func(m): return m.active_trial_card(), [
			_verb("hear_verdict", func(m, _c): return m.resolve_trial(), null, {"always": true}),
		], {"empty": "ledger.empty.law.trial"}),
		_sec("ledger.section.law.defenses", func(m): return m.defense_cards(), [
			_verb("plead", func(m, c): return m.plead(String(c.get("verb", "")))),
		]),
		_sec("ledger.section.law.history", func(m): return m.history_cards(), [], {"empty": "ledger.empty.law.history"}),
	])


static func _civic() -> Dictionary:
	return _page(&"civic", MAT_REGAL, [
		_sec("ledger.section.civic.owned", func(m): return (m.property_cards() as Dictionary).get("owned", []), [
			_verb("pay_upkeep", func(m, _c): return m.submit("property_pay_upkeep", {}), func(c): return _has_op(c, "property_pay_upkeep")),
			_verb("make_home", func(m, c): return m.submit("set_hearth_home", {"building_id": c.get("building_id")}), func(c): return _has_op(c, "set_hearth_home")),
		], {"empty": "ledger.empty.civic.owned"}),
		_sec("ledger.section.civic.for_sale", func(m): return (m.property_cards() as Dictionary).get("for_sale", []), [
			_verb("buy_property", func(m, c): return m.submit("purchase_property", {"building_id": c.get("building_id")}), func(c): return _has_op(c, "purchase_property")),
		], {"empty": "ledger.empty.civic.for_sale"}),
		_sec("ledger.section.civic.council", func(m): return m.council_cards(), [
			_verb("seek_promotion", func(m, c): return m.submit("promote_rank", {"faction": c.get("faction_id")})),
		], {"empty": "ledger.empty.civic.council"}),
		_sec("ledger.section.civic.directives", func(m): return m.directive_cards(), [
			_verb("issue_directive", func(m, c): return m.submit("set_directive", {"directive": c.get("directive")})),
		], {"empty": "ledger.empty.civic.directives"}),
	])


static func _war_sea() -> Dictionary:
	return _page(&"war_sea", MAT_WORKED, [
		_sec("ledger.section.war_sea.walls", func(m): return m.siege_card(), [
			_verb("repair_walls", func(m, c): return m.submit("wall_repair", {"settlement_id": c.get("settlement_id"), "section_id": "gatehouse", "coin_budget": 50}),  # theme-lint: ok (M8 wall_repair op args)
				func(c): return _has_op(c, "wall_repair")),
		]),
		_sec("ledger.section.war_sea.bank", func(m): return m.bank_card()),
		_sec("ledger.section.war_sea.voyages", func(m): return m.voyage_card()),
		_sec("ledger.section.war_sea.vessels", func(m): return m.vessel_cards(), [
			_verb("advance_hull", func(m, c): return m.submit("shipyard_advance_or_launch", {"vessel_id": c.get("vessel_id"), "action": "advance_stage"}),
				func(c): return _has_op(c, "shipyard_advance_or_launch")),
			_verb("launch", func(m, c): return m.submit("shipyard_advance_or_launch", {"vessel_id": c.get("vessel_id"), "action": "launch"}),
				func(c): return _has_op(c, "shipyard_advance_or_launch")),
			_verb("careen", func(m, c): return m.submit("shipyard_careen_refit", {"vessel_id": c.get("vessel_id")}), func(c): return _has_op(c, "shipyard_careen_refit")),
		], {"empty": "ledger.empty.war_sea.vessels"}),
	])


static func _election() -> Dictionary:
	return _page(&"election", MAT_REGAL, [
		_sec("ledger.section.election.ledger", func(m): return m.ledger_card()),
		_sec("ledger.section.election.campaigns", func(m): return m.campaign_cards(), [
			_verb("count_votes", func(m, c): return m.tally(int(c.get("campaign_id", 0))), func(c): return String(c.get("state", "")) == "open"),
		], {"empty": "ledger.empty.election.campaigns"}),
		_sec("ledger.section.election.platforms", func(m): return m.platform_cards(), [
			_verb("stand", func(m, c): return m.stand(_open_campaign(m), String(c.get("platform_id", ""))), func(_c): return true),
			_verb("give_speech", func(m, c): return m.deliver_speech(_open_campaign(m), String(c.get("platform_id", "")))),
		]),
		_sec("ledger.section.election.electors", func(m): return m.elector_cards(_open_campaign(m)), [
			_verb("lobby", func(m, c): return m.lobby(int(c.get("campaign_id", 0)), int(c.get("elector_id", 0)))),
		], {"empty": "ledger.empty.election.electors", "limit": 12}),
	])


## The first campaign the slot can still act in (0 when there is none).
static func _open_campaign(m: Object) -> int:
	for c_v: Variant in m.campaign_cards():
		var c: Dictionary = c_v
		if bool(c.get("enabled", false)):
			return int(c.get("campaign_id", 0))
	return 0


# ------------------------------------------------------------------ realm houses (M12 hubs)

## A realm-house page: the house's summary, then its houses grouped by category, each with its own verbs (the
## model's action_details, already in the player's words). `register` picks the material: regal houses on gilt,
## worked crafts on the worked-goods material.
static func _hub(id: StringName, prefix: String, raw_key: String, cats: Array, register: String) -> Dictionary:
	var mat := MAT_REGAL if register == "regal" else MAT_WORKED
	var secs: Array = [_sec("ledger.section.houses.summary", func(m): return m.summary_card())]
	var dyn := func(m, c) -> Array: return _hub_verbs(m, c, raw_key)
	if cats.is_empty():
		var fn := func(m): return m.institution_cards() if prefix == "institutions" else m.enterprise_cards()
		secs.append(_sec("ledger.section.houses.all", fn, [], {"dyn_verbs": dyn}))
	else:
		for cat_v: Variant in cats:
			var cat := String(cat_v)
			var fn: Callable
			if prefix == "civic_martial":
				fn = func(m): return m.system_cards(cat)
			else:
				fn = func(m): return m.cards(cat)
			secs.append(_sec("panel.%s.category.%s" % [prefix, cat], fn, [], {"dyn_verbs": dyn}))
	return _page(id, mat, secs)


static func _hub_verbs(m: Object, c: Dictionary, raw_key: String) -> Array:
	var out: Array = []
	var rid := String(c.get(raw_key, ""))
	if rid == "":
		return out
	for d_v: Variant in c.get("action_details", []):
		var d: Dictionary = d_v
		var op := String(d.get("op", ""))
		if op == "":
			continue
		out.append({"id": "op_%s" % op, "label": String(d.get("label", "")),
			"call": func(mm, _cc): return mm.dispatch_action(rid, StringName(op), {})})
	return out
