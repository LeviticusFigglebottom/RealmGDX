# W reach: travel (item 3) and lord play (item 4)

Work in progress (claude/cloud-w-travel). Full audit, file:line refs and the Photograph list follow in the next push.

## Item 3 travel: what is live now (default walked valley, region off)
- Fast travel: the wayfarers' waystone card (`valley_pillar_hub.gd`, ValleyRoadTravel.waystone_card) lists roads with km, hours, risk.
  A trip runs the LivingClock on by the trip's hours, sends `travel_settlement` over the CommandBus, builds the destination's ground and
  sets the body down by its wayfarers' stone (`game/scenes/valley/valley_road_travel.gd`).
- Road encounters met in the walked world (bandits as real fighters with pay/fight/flee; caravan escort/raid; road watch; pilgrims; broken cart),
  with purse/fine/standing/Chronicle deed consequences; the outcome is saved in the TRVL trip row.
- News on arrival card: date, arrival digest, the market here against the one left.
- Counting house table in the market (`valley_travel_places.gd`): deposit, withdraw, letter of credit, cash a letter at another branch, loan, repay;
  a defaulted loan posts an M8 bounty and a ValleySurfaces fine.
- Ferry landing by the jetty: crossing to the lakeland hamlet, fare, no road encounter, closed at night / in storms.

Test: `game/tests/w_travel/test_w_travel_live.gd` (New Journey through the launcher, interact key and card buttons only).
