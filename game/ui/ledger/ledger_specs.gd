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
const SettingsModsSaveModelT := preload("res://ui/models/settings_mods_save_model.gd")
const CraftingWorkshopModelT := preload("res://ui/models/crafting_workshop_model.gd")
const HomesteadFamilyModelT := preload("res://ui/models/homestead_family_model.gd")
const StealthHeistModelT := preload("res://ui/models/stealth_heist_model.gd")
const DepthRealmModelT := preload("res://ui/models/depth_realm_model.gd")
const CourtPoliticsFaithModelT := preload("res://ui/models/court_politics_faith_model.gd")
const WhoMay := preload("res://ui/ledger/who_may.gd")
const TacticalCombatModelT := preload("res://ui/models/tactical_combat_model.gd")

## Chapters (the window's tabs) in order, and the pages of each in order. The order never changes with the skin.
## The UI kit's realm materials (game/ui/kit/ui_art.gd): written records, worked goods and arms, courts and menus.
const MAT_WRITTEN := "manuscript"
const MAT_WORKED := "forge_iron"  # theme-lint: ok (UI realm material id, ui_art.gd)
const MAT_REGAL := "menu_gilt"

const CHAPTERS: Array[StringName] = [&"journey", &"livelihood", &"pursuits", &"arms", &"law", &"houses"]
const CHAPTER_PAGES := {
	&"journey": [&"journal", &"character", &"atlas", &"site_dungeons", &"codex", &"new_journey", &"theme_choice", &"mods"],
	# Stage 3 C5 (Phase B): the worked crafts, the homestead, the quiet trades, mounts and ships, court and faith, the
	# fight itself.
	&"pursuits": [&"workshop", &"homestead", &"heist", &"depth", &"court", &"tactics"],
	&"livelihood": [&"market", &"needs", &"camp"],
	&"arms": [&"spells", &"war_band", &"companions"],
	&"law": [&"law", &"civic", &"war_sea", &"election"],
	&"houses": [&"institutions", &"enterprise", &"civic_martial", &"artisans", &"agrarian", &"court_spectacle"],
}

## Pages about setting a journey up, not about living it: during a journey the index leaves them out (they stay
## bound, and open where they are asked for by name: the title's Mods link, New Journey).
const BEFORE_THE_JOURNEY: Array[StringName] = [&"new_journey", &"theme_choice", &"mods"]


## The pages in play, chapter by chapter: every page of CHAPTER_PAGES but those on the out-of-play list
## (data/ui/out_of_play.json, docs/cloud/ct/LEDGER.md: a page about something no player meets in the walked world).
static func page_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for ch: StringName in CHAPTERS:
		out.append_array(pages_of_chapter(ch))
	return out


## A chapter's pages in play, in order.
static func pages_of_chapter(ch: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for pid_v: Variant in CHAPTER_PAGES.get(ch, []):
		if not OutOfPlay.page_hidden(StringName(pid_v)):
			out.append(StringName(pid_v))
	return out


## Every page the code can draw, out of play or not (the hidden pages' own model tests).
static func all_page_ids() -> Array[StringName]:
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
			var sm := SpellComposerModelT.new(bridge as ValleyM9SpellBridge, slot, st)
			var gs: Variant = s.get(&"game_session") if s != null else null
			sm.craft = (gs as GameSession).get_subsystem(SpellCraft.SUB_NAME) as SpellCraft if gs is GameSession and bridge != null else null      # (asked, never made: a session outside the walked valley has none)
			return sm
		&"mods":
			# The data-pack mod manager: the host stages packs for the next start; it works on the title too (no session).
			return SettingsModsSaveModelT.new(s, slot, st, slot == 0, String(ctx.get("mods_dir", "")))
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
		&"workshop": return CraftingWorkshopModelT.new(s, slot, st)
		&"homestead": return HomesteadFamilyModelT.new(s, slot, st)
		&"heist": return StealthHeistModelT.new(s, slot, st)
		&"depth": return DepthRealmModelT.new(s, slot, st)
		&"court": return CourtPoliticsFaithModelT.new(s, slot, st)
		&"tactics": return TacticalCombatModelT.new(s, slot, st)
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
		&"mods": return _mods()
		&"workshop": return _workshop()
		&"homestead": return _homestead()
		&"heist": return _heist()
		&"depth": return _depth()
		&"court": return _court()
		&"tactics": return _tactics()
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
		_sec("ledger.section.character.attributes", func(m): return m.attribute_cards(), [
			_verb("raise_attribute", func(m, c): return m.raise_attribute(String(c.get("attribute", ""))), func(c): return _has_op(c, "raise_attribute")),
		]),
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
		], {"choices": true}),
		_sec("ledger.section.spells.forms", func(m): return _spell_choices(m, "form"), [
			_verb("choose", func(m, c): return m.set_form(String(c.get("choice", ""))), func(c): return not bool(c.get("chosen", false))),
		], {"choices": true}),
		_sec("ledger.section.spells.reagents", func(m): return _spell_choices(m, "reagent"), [
			_verb("bind_reagent", func(m, c): return m.set_reagent(String(c.get("choice", ""))), func(c): return not bool(c.get("chosen", false))),
			_verb("unbind_reagent", func(m, _c): return m.set_reagent(""), func(c): return bool(c.get("chosen", false))),
		], {"empty": "ledger.empty.spells.reagents", "choices": true}),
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
		], {"choices": true}),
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
			_verb("clear_disguise", func(m, _c): return m.clear_disguise(), func(c): return String(c.get("disguise_faction", "")) != "", {"always": true}),
		]),
		_sec("ledger.section.law.charges", func(m): return m.charge_cards(), [], {"empty": "ledger.empty.law.charges"}),
		_sec("ledger.section.law.trial", func(m): return m.active_trial_card(), [
			_verb("hear_verdict", func(m, _c): return m.resolve_trial(), null, {"always": true}),
		], {"empty": "ledger.empty.law.trial"}),
		_sec("ledger.section.law.defenses", func(m): return (m.defense_cards() as Array).filter(func(c: Dictionary) -> bool: return bool(c.get("enabled", false))), [
			_verb("plead", func(m, c): return m.plead(String(c.get("verb", "")))),
		], {"empty": "ledger.empty.law.defenses"}),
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
			_verb("seek_promotion", func(m, c): return m.seek_promotion(String(c.get("faction_id", "")))),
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
		var fn := func(m): return _hub_cards(m, m.institution_cards() if prefix == "institutions" else m.enterprise_cards(), prefix)
		secs.append(_sec("ledger.section.houses.all", func(m): return _offered(fn.call(m), false), [], {"dyn_verbs": dyn}))
	else:
		for cat_v: Variant in cats:
			var cat := String(cat_v)
			var fn: Callable
			if prefix == "civic_martial":
				fn = func(m): return _hub_cards(m, m.system_cards(cat), prefix)
			else:
				fn = func(m): return _hub_cards(m, m.cards(cat), prefix)
			secs.append(_sec("panel.%s.category.%s" % [prefix, cat], func(m): return _offered(fn.call(m), false), [], {"dyn_verbs": dyn}))
	# What this person may do comes first; the houses that would turn them away are named last, each with who may enter.
	var every := func(m) -> Array:
		var out: Array = []
		for cat_v: Variant in (cats if not cats.is_empty() else [""]):
			var list: Array = m.institution_cards() if prefix == "institutions" else m.enterprise_cards() if prefix == "enterprise" else m.system_cards(String(cat_v)) if prefix == "civic_martial" else m.cards(String(cat_v))
			out.append_array(_hub_cards(m, list, prefix))
		return _offered(out, true)
	secs.append(_sec("ledger.section.houses.closed", every, [], {"hide_empty": true}))
	return _page(id, mat, secs)


## A house's lines without the two its card already tells: that it was never visited (its badge) and its list of verbs
## (its buttons).
static func _hub_cards(m: Object, cards: Array, prefix: String) -> Array:
	var hint := String(m.t("panel.%s.dormant_hint" % prefix))
	var verbs_lead := String(m.t("panel.%s.verbs_line" % prefix, {"verbs": ""})).strip_edges()
	var out: Array = []
	for c_v: Variant in cards:
		var c: Dictionary = (c_v as Dictionary).duplicate()
		c["lines"] = (c.get("lines", []) as Array).filter(func(l: Variant) -> bool:
			return String(l) != hint and not String(l).begins_with(verbs_lead))
		out.append(c)
	var holds: Dictionary = WhoMay.standing(m.session, m.player_slot)
	return out.map(func(c: Dictionary) -> Dictionary: return WhoMay.offer(m, c, holds))


## The house cards with at least one verb open to this person, or (`closed`) those with none.
static func _offered(cards: Array, closed: bool) -> Array:
	return cards.filter(func(c: Dictionary) -> bool: return bool(c.get("closed", false)) == closed)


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


# ------------------------------------------------------------------ the mod manager (Stage 3 C5)

## The data packs (DataPacks, mods/): what is installed, valid and staged for the next start, what clashes, and the
## saves on disk. Only the host stages packs and writes the manifest; a pack change takes effect on the next start.
static func _mods() -> Dictionary:
	return _page(&"mods", MAT_WRITTEN, [
		_sec("ledger.section.mods.summary", func(m): return _mods_card(m), [
			_verb("write_mod_list", func(m, _c): return m.write_enabled_manifest(), func(c): return bool(c.get("is_host", false)) and bool(c.get("manifest_dirty", false)), {"always": true}),
			_verb("open_mods_folder", func(m, _c): return m.open_mods_folder(), null, {"always": true}),
		]),
		_sec("ledger.section.mods.packs", func(m): return m.mod_pack_cards(), [
			_verb("turn_on", func(m, c): return m.set_pack_enabled(String(c.get("id", "")), true),
				func(c): return not bool(c.get("enabled_staged", false)), {"enabled_when": func(c): return bool(c.get("valid", false))}),
			_verb("turn_off", func(m, c): return m.set_pack_enabled(String(c.get("id", "")), false), func(c): return bool(c.get("enabled_staged", false))),
		], {"empty": "ledger.empty.mods.packs"}),
		_sec("ledger.section.mods.clashes", func(m): return m.mod_conflict_cards(), [], {"empty": "ledger.empty.mods.clashes"}),
		_sec("ledger.section.mods.saves", func(m): return m.save_slot_cards(), [], {"empty": "ledger.empty.mods.saves"}),
	])


# ------------------------------------------------------------------ pursuits (Stage 3 C5, Phase B)

## The workshop: every craft station and its count, the bench at work (heat, strike and finish, or stir and take off
## the fire), the masters' commissions and the crafts kept for the skilled. Inputs a recipe needs come from the
## stations in the world; here are the verbs that need none.
static func _workshop() -> Dictionary:
	return _page(&"workshop", MAT_WORKED, [
		_sec("ledger.section.workshop.summary", func(m): return m.summary_card()),
		_sec("ledger.section.workshop.bench", func(m): return m.interactive_session_card(), [
			_verb("start_cooking", func(m, _c): return m.cook_start(), func(c): return _has_op(c, "cook_start")),
			_verb("heat", func(m, _c): return m.forge_step(), func(c): return _has_op(c, "forge_step")),  # theme-lint: ok (CommandOps id)
			_verb("strike", func(m, _c): return m.forge_strike(), func(c): return _has_op(c, "forge_strike")),  # theme-lint: ok (CommandOps id)
			_verb("finish_work", func(m, _c): return m.forge_quench(), func(c): return _has_op(c, "forge_quench")),  # theme-lint: ok (CommandOps id)
			_verb("simmer", func(m, _c): return m.cook_step(), func(c): return _has_op(c, "cook_step")),
			_verb("stir", func(m, _c): return m.cook_stir(), func(c): return _has_op(c, "cook_stir")),
			_verb("take_off_fire", func(m, _c): return m.cook_pull(), func(c): return _has_op(c, "cook_pull") and _pot_has_food(c)),
		]),
		_sec("ledger.section.workshop.stations", func(m): return m.station_cards(), [], {"empty": "ledger.empty.workshop.stations"}),
		_sec("ledger.section.workshop.commissions", func(m): return m.commission_cards(), [
			_verb("collect", func(m, c): return m.m13_collect_commission(int(c.get("commission_id", 0))), func(c): return _has_op(c, "m13_collect_commission")),
			_verb("commission", func(m, c): return m.m13_place_commission(String(c.get("master_id", "")), String(c.get("craft", ""))), func(c): return _has_op(c, "m13_place_commission")),
		], {"empty": "ledger.empty.workshop.commissions"}),
		_sec("ledger.section.workshop.reserved", func(m): return m.reserved_craft_cards(), [
			_verb("make", func(m, c): return m.m13_craft_reserved(String(c.get("craft", ""))), func(c): return _has_op(c, "m13_craft_reserved")),
		], {"empty": "ledger.empty.workshop.reserved"}),
		_sec("ledger.section.workshop.patterns", func(m): return m.known_pattern_cards(), [], {"empty": "ledger.empty.workshop.patterns"}),
	])


## The homestead: the plots and the creel, the house and its trade, the estate, the family, the pastimes.
static func _homestead() -> Dictionary:
	return _page(&"homestead", MAT_WORKED, [
		_sec("ledger.section.homestead.summary", func(m): return m.summary_card()),
		_sec("ledger.section.homestead.land", func(m): return m.farm_cards(), [
			_verb("water", func(m, c): return m.farm_water(String(c.get("plot_id", ""))), func(c): return _has_op(c, "farm_water")),
			_verb("harvest", func(m, c): return m.farm_harvest(String(c.get("plot_id", ""))), func(c): return _has_op(c, "farm_harvest")),
			_verb("cast_line", func(m, _c): return m.fish_cast(), func(c): return _has_op(c, "fish_cast")),
			_verb("salt_catch", func(m, c): return m.fish_salt(_first_catch(c)), func(c): return _has_op(c, "fish_salt") and _first_catch(c) > 0),
		], {"empty": "ledger.empty.homestead.land"}),
		_sec("ledger.section.homestead.house", func(m): return m.homestead_cards(), [
			_verb("take_takings", func(m, c): return m.business_collect(String(c.get("business_id", ""))), func(c): return _has_op(c, "business_collect")),
		], {"empty": "ledger.empty.homestead.house"}),
		_sec("ledger.section.homestead.estate", func(m): return m.manor_card(), [
			_verb("take_deed", func(m, c): return m.manor_acquire(_first_tier(c)), func(c): return _has_op(c, "manor_acquire") and _first_tier(c) != ""),  # theme-lint: ok (CommandOps id)
			_verb("hire_steward", func(m, _c): return m.manor_hire(), func(c): return _has_op(c, "manor_hire")),  # theme-lint: ok (CommandOps id)
			_verb("collect_rents", func(m, _c): return m.manor_collect(), func(c): return _has_op(c, "manor_collect")),  # theme-lint: ok (CommandOps id)
			_verb("call_levy", func(m, _c): return m.manor_call_levy(), func(c): return _has_op(c, "manor_call_levy")),  # theme-lint: ok (CommandOps id)
		]),
		_sec("ledger.section.homestead.family", func(m): return m.family_cards(), [], {"empty": "ledger.empty.homestead.family"}),
		_sec("ledger.section.homestead.pastimes", func(m): return m.pastime_cards(), [
			_verb("perform", func(m, _c): return m.perform_act(), func(c): return _has_op(c, "perform_act")),
		], {"empty": "ledger.empty.homestead.pastimes"}),
	])


## True when the pot on the bench holds something to take off the fire (an empty pot cannot be pulled).
static func _pot_has_food(c: Dictionary) -> bool:
	var cs: Variant = c.get("cook_session", {})
	return cs is Dictionary and int((cs as Dictionary).get("ingredient_count", 0)) > 0


static func _first_catch(c: Dictionary) -> int:
	for k_v: Variant in c.get("creel", []):
		if k_v is Dictionary and int((k_v as Dictionary).get("catch_id", 0)) > 0:
			return int((k_v as Dictionary).catch_id)
	return 0


static func _first_tier(c: Dictionary) -> String:
	for t_v: Variant in c.get("available_tiers", []):
		if t_v is Dictionary and String((t_v as Dictionary).get("tier_id", "")) != "":
			return String((t_v as Dictionary).tier_id)
	return ""


## The quiet trades: how seen and heard you are, the locks in reach (tension at the lock's own ideal torque, the
## pick, the ward), the traps, and the pockets near you.
static func _heist() -> Dictionary:
	return _page(&"heist", MAT_WORKED, [
		_sec("ledger.section.heist.senses", func(m): return m.stealth_hud_card()),
		_sec("ledger.section.heist.locks", func(m): return m.lock_cards(), [
			_verb("work_lock", func(m, c): return m.heist_lockpick_tension(String(c.get("lock_id", "")), 90000, int(c.get("ideal_torque_pct", 50)) * 10),
				func(c): return _has_op(c, "heist_lockpick_tension") and bool(c.get("live", false))),
			_verb("ready_pick", func(m, c): return m.heist_equip_pick(String(c.get("pick_tier", ""))), func(c): return _has_op(c, "heist_equip_pick") and String(c.get("pick_tier", "")) != ""),
			_verb("test_ward", func(m, c): return m.heist_ward_check(String(c.get("lock_id", ""))), func(c): return _has_op(c, "heist_ward_check")),
		], {"empty": "ledger.empty.heist.locks"}),
		_sec("ledger.section.heist.traps", func(m): return m.trap_cards(), [
			_verb("spot_trap", func(m, c): return m.heist_detect_trap(String(c.get("trap_id", ""))), func(c): return _has_op(c, "heist_detect_trap")),
			_verb("disarm", func(m, c): return m.heist_disarm_trap(String(c.get("trap_id", ""))), func(c): return _has_op(c, "heist_disarm_trap")),
		], {"empty": "ledger.empty.heist.traps"}),
		_sec("ledger.section.heist.pockets", func(m): return m.pickpocket_card(), [
			_verb("lift", func(m, c): return _lift(m, c),
				func(c): return _has_op(c, "stealth_pickpocket") and int(_first_pocket(c)[0]) > 0),
		]),
	])


static func _lift(m: Object, c: Dictionary) -> Variant:
	var p := _first_pocket(c)
	return m.stealth_pickpocket(int(p[0]), String(p[1]))


## [npc_id, item_id] of the first pocket holding something, else [0, ""].
static func _first_pocket(c: Dictionary) -> Array:
	for p_v: Variant in c.get("pockets", []):
		if p_v is Dictionary:
			var ids: Array = (p_v as Dictionary).get("item_ids", [])
			if not ids.is_empty():
				return [int((p_v as Dictionary).get("npc_id", 0)), String(ids[0])]
	return [0, ""]


## Mounts and ships and holdings: grooming and shoeing, calming a mount, the ship's bailing and tack, a holding's
## garrison.
static func _depth() -> Dictionary:
	return _page(&"depth", MAT_WORKED, [
		_sec("ledger.section.depth.summary", func(m): return m.summary_card()),
		_sec("ledger.section.depth.mounts", func(m): return m.mount_cards(), [
			_verb("groom", func(m, c): return m.stables_groom(int(c.get("mount_id", 0))), func(c): return _has_op(c, "stables_groom")),
			_verb("shoe", func(m, c): return m.stables_shoe(int(c.get("mount_id", 0))), func(c): return _has_op(c, "stables_shoe")),
			_verb("calm", func(m, _c): return m.m13_calm_mount(), func(c): return _has_op(c, "m13_calm_mount")),
		], {"empty": "ledger.empty.depth.mounts"}),
		_sec("ledger.section.depth.ships", func(m): return m.naval_cards(), [
			_verb("bail", func(m, c): return m.m13_ship_bail(int(c.get("ship_id", 0))), func(c): return _has_op(c, "m13_ship_bail")),
			_verb("tack", func(m, c): return m.m13_ship_tack(int(c.get("ship_id", 0))), func(c): return _has_op(c, "m13_ship_tack")),
		], {"empty": "ledger.empty.depth.ships"}),
		_sec("ledger.section.depth.holdings", func(m): return m.lordship_cards(), [
			_verb("raise_garrison", func(m, c): return m.m13_lord_garrison(int(c.get("settlement_id", 0)), 1), func(c): return _has_op(c, "m13_lord_garrison")),
		], {"empty": "ledger.empty.depth.holdings"}),
	])


## Court and faith: the notables and their ambitions, the plots forming (learn, join, expose, warn), the faiths, the
## mind arts, the oaths, the sky.
static func _court() -> Dictionary:
	return _page(&"court", MAT_REGAL, [
		_sec("ledger.section.court.summary", func(m): return m.summary_card()),
		_sec("ledger.section.court.plots", func(m): return m.plot_cards(), [
			_verb("learn_secret", func(m, c): return m.discover_plot_secret(int(c.get("plot_id", 0))), func(c): return not bool(c.get("secret_known", false))),
			_verb("join_plot", func(m, c): return m.join_plot(int(c.get("plot_id", 0))), func(c): return bool(c.get("secret_known", false)) and not bool(c.get("slot_joined", false))),
			_verb("expose_plot", func(m, c): return m.expose_plot(int(c.get("plot_id", 0))), func(c): return bool(c.get("secret_known", false))),
			_verb("warn_target", func(m, c): return m.warn_plot_target(int(c.get("plot_id", 0))), func(c): return bool(c.get("secret_known", false)) and not bool(c.get("slot_warned", false))),
		], {"empty": "ledger.empty.court.plots"}),
		_sec("ledger.section.court.notables", func(m): return m.notable_cards(8), [
			_verb("back_ambition", func(m, c): return m.back_ambition(int(c.get("notable_id", 0)), _open_ambition(c)), func(c): return _open_ambition(c) != ""),
		], {"empty": "ledger.empty.court.notables"}),
		_sec("ledger.section.court.faiths", func(m): return m.faith_cards(), [], {"empty": "ledger.empty.court.faiths"}),
		_sec("ledger.section.court.mind", func(m): return m.mind_magic_card()),
		_sec("ledger.section.court.sky", func(m): return m.astronomy_card(), [
			_verb("watch_the_sky", func(m, _c): return m.advance_astronomy(), null, {"always": true}),
		]),
	])


static func _open_ambition(c: Dictionary) -> String:
	for a_v: Variant in c.get("ambitions", []):
		if a_v is Dictionary and not bool((a_v as Dictionary).get("blocked", false)) and String((a_v as Dictionary).get("state", "")) != "done":
			return String((a_v as Dictionary).get("id", ""))
	return ""


## The fight: stance and style, the great foes (engage, strike, parry the warned blow, claim what they guarded), the
## lairs, the mechanisms, the wild and its spoor, the marks of a hard childhood.
static func _tactics() -> Dictionary:
	return _page(&"tactics", MAT_WORKED, [
		_sec("ledger.section.tactics.stance", func(m): return m.combat_stance_card(), [
			_verb("stance_guard", func(m, _c): return m.set_combat_stance("guard"), func(c): return String(c.get("stance", "")) != "guard"),
			_verb("stance_flow", func(m, _c): return m.set_combat_stance("flow"), func(c): return String(c.get("stance", "")) != "flow"),
			_verb("stance_press", func(m, _c): return m.set_combat_stance("press"), func(c): return String(c.get("stance", "")) != "press"),
		]),
		_sec("ledger.section.tactics.foes", func(m): return m.boss_cards(), [
			_verb("engage", func(m, c): return m.engage_boss(int(c.get("boss_id", 0))), func(c): return not bool(c.get("slot_engaged", false)) and not bool(c.get("defeated", false))),
			_verb("strike", func(m, c): return m.strike_boss(int(c.get("boss_id", 0))), func(c): return bool(c.get("slot_engaged", false)) and not bool(c.get("defeated", false))),
			_verb("parry", func(m, c): return m.parry_boss_telegraph(int(c.get("boss_id", 0)), String(c.get("telegraph_dir", ""))), func(c): return bool(c.get("telegraph_active", false))),
			_verb("claim_relic", func(m, c): return m.claim_boss_relic(int(c.get("boss_id", 0))), func(c): return bool(c.get("relic_claimable", false))),
		], {"empty": "ledger.empty.tactics.foes"}),
		_sec("ledger.section.tactics.lairs", func(m): return m.lair_cards(), [
			_verb("mark_lair", func(m, c): return m.discover_lair(int(c.get("lair_id", 0))), func(c): return not bool(c.get("discovered", false))),
			_verb("clear_lair", func(m, c): return m.clear_lair(int(c.get("lair_id", 0))), func(c): return bool(c.get("discovered", false)) and not bool(c.get("cleared", false))),
		], {"empty": "ledger.empty.tactics.lairs"}),
		_sec("ledger.section.tactics.wild", func(m): return m.wildlife_cards(), [], {"empty": "ledger.empty.tactics.wild"}),
		_sec("ledger.section.tactics.scars", func(m): return m.hardship_scars_card()),
	])


## What the Mod Manager says first: how many packs are on, and what waits for the next start. (The model's own summary
## counts preferences, bindings and telemetry; the Settings window is where a player meets those.)
static func _mods_card(m: Object) -> Dictionary:
	var c: Dictionary = (m.summary_card() as Dictionary).duplicate()
	c["title"] = m.t("ledger.mods.card_title")
	var on := int(c.get("enabled_pack_count", 0))
	var lines: Array = []
	lines.append(m.t("ledger.mods.none_on") if on == 0 else m.tp("ledger.mods.count_on", on))
	lines.append(m.t("ledger.mods.how"))
	lines.append(m.t("ledger.mods.folder", {"path": UiStrings.may_break(m.mods_folder())}))
	if bool(c.get("restart_required", false)) or bool(c.get("manifest_dirty", false)):
		lines.append(m.t("settings_panel.mods.restart_required_line"))
	c["lines"] = lines
	return c
