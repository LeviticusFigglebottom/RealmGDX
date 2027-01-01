# How another lane opens a talk

Two ways. The page itself (six rows at most, questions on a second page, no name he has not heard) is made by one rule for everybody: `game/dialogue/talk_menu.gd` with `data/dialogue/talk_menu.json`. Never draw your own.

## 1. A talk of your own: TalkScenes

For somebody who has something to tell: a steward's report, a messenger, a plea. Words are data, rules are yours. Pattern: `data/quests/talks/example.json`, tried in `game/tests/people_p4/test_talk_scenes.gd`.

1. Write `data/quests/talks/<id>.json`: `who` (the resident's key), `owner`, `starts_when`, `speaks_first` (he calls, then opens at 2.5 m), `nodes`. A node has `says` (three or four short sentences), `again` (when he comes back) and `rows`. A row has `say` and `answer`, and if need be `when`, `after`, `to` (another node: that is the paging), `do`, `ends`, `service` (an ordinary row such as `flagon:room`).
2. Give the facts: extend `TalkScenes.Owner`. `talk_fact(slot, name, person)` answers every `when` and every `{word}` in a text; `talk_act(slot, name, person)` does what `do` names. Say only what a system really holds: a fact you have not got is a sentence left out, not a guess.
3. `TalkScenes.of(session).own("<owner>", owner)`, then `begin(slot, "<id>")`. Somebody who is no resident: `place_person(slot, key, name, body)`; put him there again after a load.
4. A row that stays after the scene until something is settled: `keep_row(...)`, `drop_row(...)`.

A report in this shape: the first node says how he stands in a few sentences; one row for each thing he may ask on ("What do I owe?", "Who is against me?"), each with its own answer; one row that leads to the matter; "That will do." with `ends`. Six rows on a node, no more.

## 2. A row in everybody's talk

Add `{"id": "mine:thing", "label": ...}` to `resp["menu"]` where the others do (`ValleyTalk._decorate`) and answer the id in `choose`. Then give the id's prefix a line in `talk_menu.json`: `class` (`matter` first page, `service`, `stake`, `question` second page, `answer` when they wait for yes or no), `order`, `once`, and `after`, `not_with`, `together` where one row depends on another. An id the table does not know counts as a question, and `test_talk_menu` goes red.

## Names

He may ask about a person when he has met them, been told of them or read of them. `TalkMenu` learns names from what is said to him. One who took over a person of the town (`KnownHere`) knows them all, and is asked for his own kin and household first.

## Work somebody asks for

First what is wrong, in one sentence; then, on asking, what he wants done and by when. A giver's own words are `first` and `reply` in `quests/giver_work.json`; for another's trouble `ValleyQuestBoard.matter_of` gives the sentence (`quests/matter_words.json`; a story line: `lead.notice.matter`).
