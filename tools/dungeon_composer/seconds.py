# second rows, so that no place has two rooms by one name; the names of the two floors
def sec(g,beat,row): g[beat].append(row)
sec(wet,"down",T("the wet stair",[["stair"],["crates","*",.8,10,1]],L("88a8a0",1.5),stone=1))
sec(wet,"up",T("the drain stair",[["stair"],["pipe","*",.5,1,38,40]],L("a09070",1.5),stone=2))
sec(wet,"side",T("the rope store",[["coil","c",.25,.3],["coil","c",.7,.65],["crates","n",.6,10,1]],L("b08858",1.4,[.4,.4,.4,"ffb468",2.6,7]),stone=2))
sec(rock,"side",T("the blocked drift",[["mound","c",.7,.35,16,10,"drock"],["prop","e",.5,14,46],["berth","s",.35,12]],L("98887a",1.3,[.35,.5,.5,"ffc890",2.6,7]),stone=2))
if "GR" in globals():
    sec(hall,"side",T("the porter's cell",[["berth","n",.4,12],["stone","e",.6,8,30],["coil","c",.3,.7]],L("a08868",1.4,[.4,.4,.4,"ffc078",2.4,7]),stone=3))
    sec(hall,"down",T("the lower stair",[["stair"],["wax","c",.85,.15]],L("9890a0",1.5),stone=3))
    sec(hall,"up",T("the last landing",[["stair"],["cloth","*",.5,2,44,9,30]],L("b0a898",1.5),stone=0))
    sec(cold,"side",T("the sledge bay",[["crates","n",.5,10,2],["coil","c",.75,.7],["mound","c",.2,.7,10,6,"sice"]],L("a0b8cc",1.5,[.5,.5,.5,"d8ecff",2.8,8]),stone=0))
    sec(root,"side",T("the snare hollow",[["coil","c",.3,.35],["prop","e",.5,14,46],["dead","c",.65,.65]],L("98986c",1.4,[.5,.5,.5,"f0e0a0",2.6,7]),stone=2))
    sec(fire,"down",T("the lower stair",[["stair"],["crates","*",.8,10,1]],L("b08068",1.5),stone=3))
    sec(fire,"up",T("the last landing",[["stair"],["mound","c",.85,.85,9,4,"sash"]],L("b8a090",1.5),stone=0))
FL={"bearers_fire":["the great shaft","the king's floor"],"pumps":["the old drain","the pump floor"],"undermining":["the three bridges","the hollow under them"],
 "sun_on_the_steps":["the terraces","the shut floor"],"one_weight":["the bridges of the house","the warden's floor"],"answering_note":["the hollow hill","the stone's heart"],"turning_tower":["the star well","the foot of the well"],
 "house_of_names":["the vault","the older vault"],"one_lamp":["the ring","the dark under the ring"],"ice_floor":["the rift in the ice","the ship's hall"],"cooling_lava":["the smiths' ring","the hall under the fire"],
 "watered_roots":["the court","the cellar of roots"],"cells":["the ward","the forgotten ward"],"drowned_stair":["the water stair","the river's floor"],"bait":["the hunters' rift","the den"]}
for k in ideas: words[k]["floors"]=FL[k]
# mine and cove were too brown and too dark (seen in the window, 29 Dec): lighter, and not every room by lamplight
def tone(g,label,col=None,e=None,stone=None):
    n=0
    for rows in g.values():
        if isinstance(rows,list):
            for r in rows:
                if isinstance(r,dict) and r.get("label")==label:
                    n+=1
                    if col: r["light"]["fill"][0]=col
                    if e: r["light"]["fill"][1]=e
                    if stone is not None: r["stone"]=stone
    assert n==1,(label,n)
tone(wet,"the sluice hall","78a8a0",2.0); tone(wet,"the great drain","7ca89c",1.7); tone(wet,"the packing floor","d0a070",1.8,3)
tone(wet,"the sleeping berths","a08868",1.5); tone(wet,"the silt beds","90ac80",1.9); tone(wet,"the landing","98a8a8",1.9,3); tone(wet,"the drowned man's box","90b0b0",1.8)
tone(wet,"the lookout","8cb0bc",2.0)
tone(rock,"the hall on four pillars","98a4b4",2.0); tone(rock,"the propped roof","b0a890",2.0,0); tone(rock,"the far bank","98a8b4",2.0,3); tone(rock,"the bad ground","9cacb8",2.1)
tone(rock,"the goblins' kitchen","d88850",1.8); tone(rock,"the sleeping hollow","7c94b8",1.7); tone(rock,"the foot of the crack","98a4b0",1.9,0); tone(rock,"the seam","b09878",1.7,2); tone(rock,"the first gallery","90a8b8",1.8)
