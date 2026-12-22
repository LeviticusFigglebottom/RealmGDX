# Lane ui-review (Stage 4)

Every screen the cloud built without a GPU, looked at on real Vulkan frames and fixed. Look at them again with
`game/tools/visual_audit/ui_review.gd` (groups, `pages=`, `begin=`, `take=`, `res=`; its header lists them; pass
`--player-session` to see the vault as a player does).

## Shared pieces

- `ui/kit/card_button.gd`: a card that is one button (heading, lines, wax seal when chosen); grows with its words.
- `ui/kit/more_below.gd`: the fade and "More below" over a cut column.
- `ui/kit/plain_words.gd`: the last hand over a card's line (shorthand to words, noughts left out).
- `ui/kit/modal_card.gd`: shows an older modal (inn, hamlet, vault) on the shared interaction card. The old panel stays
  as the system's state and is what headless tests read; `ModalCard.force` turns the card on headless.

## Decisions

- New Journey: ways to begin come first, as six cards with their pitch; then the six worlds; seed and setting last.
- "Daggerfall Classic" is "The Wide Country" to players (another game's name; the preset id is unchanged).
- Origin page: the place on the left, who you are on the right; "a newcomer" is a card like the residents.
- A resident taken over has a body that fits their name and age.
- A journey begun by a chosen way opens with one card that says who you are, why, and where to go first
  (`orientation.json` `offer_ways`); with no way chosen the old question is asked as before.
- Realm Ledger: opens on the journal; the three pages about setting a journey up are left out of its index during a
  journey (they still open by name); cards two to a row; sets of choices are plaques; one shared refusal is said once;
  a card never lists what there is none of.
- Rulers, heirs and children are not offered as travelling companions on the ledger page.
- The War Council Table puts the decrees first for whoever may give one; wars are listed only for the ruler.
- Money reads "coin" in every UI string (`screen.words.money`); the ledger's "cp" stays in code.
- The ready-made smuggler is Isolde Vane (the face is a woman's; the old name was a man's).
- Standings, prices and the law are words on the hub pages ("Apprentice", "Scarce", "The watch is not looking"), with the
  shape in front kept for players who do not see the colour; no bracketed capitals.
- Keys are named in prose as they are printed on the board (`ValleyOrientation.PRINTED_KEYS`).
