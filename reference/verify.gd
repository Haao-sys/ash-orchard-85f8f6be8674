extends SceneTree
## Offline acceptance executable. A nonzero failure count is a failing process.
const Game=preload("res://cycle.gd")
const Map=preload("res://helix.gd")
const DEFAULT:=7029
var checks:=0
var failures:=0
func expect(ok:bool,why:String)->void:
    checks+=1
    if not ok:
        failures+=1
        if failures<11:printerr("FAIL ",why)
func occupied(where:Dictionary,p:Vector2i)->void:
    expect(not p in where and Map.dist(p)<=4,"unique, in bounds")
    where[p]=true
func layouts()->void:
    var seen:={}
    var all:=Map.tiles()
    expect(all.size()==61 and Map.dist(Map.HOME,Map.EXIT)==6,"axial metric")
    for n in range(160):
        var sid:=posmod(n*13297,1000000)
        for stage in 5:
            var v:=Map.build(sid,stage)
            var snapshot:=str(v)
            expect(snapshot==str(Map.build(sid,stage)),"local deterministic rng")
            expect(not snapshot in seen,"distinct maps in sample")
            seen[snapshot]=true
            expect(v.blocks.size()==8+stage and v.vents.size()==3+stage,"depth quotas")
            expect(v.spawns.size()==[3,4,5,6,6][stage] and v.items.size()==5,"spawn quotas")
            expect(v.buds.size()==(3 if stage==3 else 2),"seeds")
            var used:={Map.HOME:true,Map.EXIT:true}
            for p in v.blocks:occupied(used,p)
            for p in v.vents:
                occupied(used,p)
                expect(v.vents[p]>=0 and v.vents[p]<4 and Map.dist(p,Map.HOME)>1,"vent offset")
            for p in v.buds:occupied(used,p)
            for p in v.items:occupied(used,p)
            var boss:=0
            for unit in v.spawns:
                occupied(used,unit[1])
                if unit[0]=="Crown":boss+=1
                expect(Map.dist(unit[1],Map.HOME)>=3,"spawn safety")
            expect(boss==int(stage==4),"boss unique")
            var seen_floor:=Map.reach(v.blocks,Map.HOME)
            expect(seen_floor.size()+v.blocks.size()==61 and Map.EXIT in seen_floor,"connected stair")
            for p in all:expect((p in seen_floor)!=(p in v.blocks),"all tiles reachable or blocked")
    print("R1   160 seeds x 5 floors = ",seen.size()," distinct connected maps, exclusive spawns, deterministic.")
func mock():
    var a:=Game.new(DEFAULT)
    a.actor=Vector2i.ZERO;a.hostiles=[];a.field.blocks.clear();a.field.items.clear();a.field.vents.clear();a.buds.clear()
    return a
func inject(a,kind:String,q:int,r:int)->Dictionary:
    var e:Dictionary=a.spawn(kind,Vector2i(q,r),a.hostiles.size())
    a.hostiles.append(e)
    return e
func invalid(a,code:String)->void:
    var before:String=a.digest()
    var prognosis:Dictionary=a.predict(code)
    expect(not prognosis.ok and a.digest()==before,"unsafe preview")
    expect(not a.act(code) and a.digest()==before and not a.rejected.is_empty(),"invalid command "+code)
func battle()->void:
    var a=mock()
    for code in ["0","1","B","FG","KQ","AAA","FA","V","","Z","QZ"]:invalid(a,code)
    a.field.blocks[Vector2i.RIGHT]="void"
    invalid(a,"E");expect(a.act("CE") and a.actor==Vector2i(2,0) and a.sap==2,"blink over hole")
    a=mock()
    var p:=inject(a,"Husk",1,0)
    expect(a.act("E") and p.life==2 and a.actor==Vector2i.ZERO and a.sap==5,"contact and energy")
    expect(p.danger==[a.actor] and a.life==17,"first contact warns")
    expect(a.act(".") and a.life==16 and p.rest==1 and a.turns==2,"guard partial")
    expect(a.act("Q") and p.rest==0 and p.danger.is_empty(),"one turn recovery")
    a=mock()
    p=inject(a,"Husk",1,0)
    a.act(".")
    expect(a.act("FE") and p.p==Vector2i(2,0) and p.life==1 and p.danger.is_empty() and a.life==17,"push and daze")
    expect(a.stats.cancels==1 and a.stats.pushes==1 and a.sap==3,"cancel intent")
    invalid(a,"CE")
    a=mock()
    p=inject(a,"Husk",2,0)
    a.field.blocks[Vector2i.RIGHT]="basalt"
    invalid(a,"FE")
    a.field.blocks.clear();a.field.blocks[Vector2i(3,0)]="void"
    expect(a.act("FE") and a.hostiles.is_empty() and a.score==20 and a.stats.pushes==0,"pin crush")
    a=mock();p=inject(a,"Husk",2,0);var back:=inject(a,"Husk",3,0)
    expect(a.act("FE") and a.hostiles.size()==1 and a.hostiles[0].id==back.id,"first only")
    a=mock();p=inject(a,"Thorn",3,0)
    expect(a.act(".") and p.danger.size()==4 and Vector2i(-1,0) in p.danger,"thorn four tiles")
    a.act("Q")
    expect(a.life==17 and p.rest==1,"evade fixed attack")
    a=mock();p=inject(a,"Teller",1,1)
    expect(a.act(".") and p.danger.size()==3 and a.actor in p.danger,"teller triple")
    expect(a.act(".") and a.life==15,"teller partial guard")
    a=mock();p=inject(a,"Crown",2,0)
    expect(not a.open_gate() and a.act(".") and a.actor in p.danger and p.danger.size()>7,"boss ring")
    for q in p.danger:expect(Map.dist(q,p.p)==2,"radius lock")
    a.act(".");a.act(".")
    expect(p.danger.size()==7 and p.times==1,"burst after ring")
    a.act("FE")
    expect(p.p==Vector2i(2,0) and p.life==11 and a.stats.cancels==1,"immovable boss")
    a=mock();p=inject(a,"Husk",2,0);a.field.blocks[Vector2i.RIGHT]="basalt"
    a.act(".")
    expect(p.p!=Vector2i(2,0) and Map.walkable(a.field.blocks,p.p),"BFS round a wall")
    a=mock();a.sap=1;inject(a,"Husk",1,0)
    invalid(a,"FE");invalid(a,"CA");a.act(".");expect(a.sap==3,"restores")
    print("R2   six directions, resources, movement, collision, all four intentions and lockouts.")
func resources()->void:
    var a=mock()
    a.buds.append(Vector2i.RIGHT);a.sap=2
    expect(not a.open_gate() and a.act("E") and a.score==40 and a.open_gate() and a.sap==3,"last seed")
    a.field.items[a.actor]="dew";a.act(".")
    expect(not a.field.items.is_empty(),"leave full dew")
    a.life=15;a.act(".");expect(a.life==17 and a.field.items.is_empty(),"dew cap")
    a.field.items[a.actor]="flask";a.flasks=3;a.life=1
    expect(a.act("V") and a.flasks==3 and a.life==7 and a.field.items.is_empty(),"consume then refill")
    a.field.items[a.actor]="sun";a.sap=0;a.act(".")
    expect(a.sap==5 and a.field.items.is_empty(),"sap")
    a=mock()
    a.field.vents[a.actor]=3
    var bits:=[]
    for i in range(1,10):
        if a.hot(a.actor,i):bits.append(i)
    expect(bits==[1,5,9],"vent phase")
    a.act(".");expect(a.life==16 and a.stats.burns==1,"shield vent")
    a=mock();var p:=inject(a,"Husk",1,0);p.life=1;p.danger=[a.actor]
    a.field.vents[p.p]=3
    expect(a.act(".") and a.life==17 and a.stats.spoils==1 and a.hostiles.is_empty(),"vent before enemy")
    a=mock()
    a.life=1;a.field.vents[a.actor]=3;inject(a,"Husk",1,0)
    a.act(".");expect(a.mode=="lost" and a.life==0 and a.cause=="Cinders","hazard KO")
    invalid(a,"V")
    a=mock();a.actor=Map.EXIT-Vector2i.RIGHT;a.field.vents[Map.EXIT]=3
    a.life=1;a.sap=0
    expect(a.act("E") and a.mode=="draft" and a.life==1 and a.score==60,"stair before hazard")
    invalid(a,"E");invalid(a,"4")
    expect(a.act("1") and a.turns==0 and a.steps==1 and a.depth==1 and a.sap==a.max_sap and a.history==["E","1"],"one graft at no turn cost")
    a=mock();a.actor=Map.EXIT-Vector2i.RIGHT;inject(a,"Crown",2,1)
    expect(a.act("E") and a.mode=="play" and not a.open_gate(),"boss gate locked")
    for k in 8:
        a=mock();a.life=5;a.sap=1;a.mode="draft";a.options=[k]
        expect(a.act("1") and a.earned==[k] and not k in a.options,"graft "+str(k))
        expect(a.options.size()==3 and a.options[0]!=a.options[1] and a.options[1]!=a.options[2] and a.options[0]!=a.options[2],"unique choices")
        a.actor=Vector2i.ZERO;a.hostiles=[];a.field.vents.clear();a.field.items.clear();a.buds.clear();a.field.blocks.clear()
        match k:
            0:
                p=inject(a,"Husk",1,0);a.act("E");expect(p.life==1,"flint")
            1:expect(a.max_sap==7 and a.sap==7,"canteen")
            2:
                a.field.vents[a.actor]=3;a.act(".");expect(a.life==8,"shell")
            3:
                a.field.vents[Vector2i.RIGHT]=3;a.act("E");expect(a.life==8 and a.stats.burns==0,"ash")
            4:
                p=inject(a,"Husk",1,0);a.act("FE");expect(a.stats.kills==1,"hemlock")
            5:
                a.sap=1;expect(a.act("CE") and a.sap==0,"silk")
            6:expect(a.life==12 and a.max_life==21,"hearth")
            7:
                p=inject(a,"Thorn",1,0);a.act("FE");expect(a.life==10,"bellflower")
    print("R3   seeds, all pickups, vent cadence, turn order, stairs, Crown lock and eight grafts.")
func check_tape(n:int,slot:int,steps:int,hp:int,score:int,mods:Array)->void:
    var route:=FileAccess.get_file_as_string("res://win%d-%d.txt"%[n,slot]).strip_edges().split(",")
    var a:=Game.new(n)
    var gates:=[]
    var tick:=0
    for code in route:
        var orig:=a.digest()
        var expected:=a.predict(code)
        expect(expected.ok and orig==a.digest(),"preview immutable "+str(tick))
        expect(a.act(code),"valid input "+code)
        expect(expected.ok and a.digest()==expected.digest,"preview equals execution")
        var occupied_now:={a.actor:true}
        for e in a.hostiles:
            expect(e.life>0 and a.walk(e.p) and not occupied_now.has(e.p),"live unique cells")
            occupied_now[e.p]=true
        expect(a.steps==a.history.size()-a.earned.size() and a.life>0 and a.life<=a.max_life and a.sap>=0 and a.sap<=a.max_sap,"range")
        if a.mode in ["draft","won"]:
            gates.append(a.steps)
            expect(a.buds.is_empty() and a.open_gate() and a.actor==Map.EXIT,"legal exit")
        tick+=1
    expect(a.mode=="won" and a.score==score and a.life==hp and a.steps==steps,"win stats")
    expect(a.earned==mods and a.stats.picks==11 and gates.size()==5,"full route")
    var base:int=11*40+5*60+a.stats.kills*20+80
    expect(a.score==base+hp*2,"score arithmetic")
    invalid(a,".");invalid(a,"1")
    print("R4   ",n,"/",slot," gates ",gates," score ",a.score," HP ",a.life," grafts ",a.earned," kills ",a.stats.kills," shots ",a.stats.fires," blinks ",a.stats.blinks)
    a.reset(n);expect(a.digest()==Game.new(n).digest(),"clean restart")
func _init()->void:
    layouts();battle();resources()
    check_tape(DEFAULT,0,111,21,1262,[4,2,6,0])
    check_tape(DEFAULT,1,115,16,1332,[4,5,1,0])
    check_tape(530108,0,128,21,1342,[7,6,0,4])
    check_tape(999999,1,105,13,1326,[0,1,4,5])
    var g:=Game.new()
    for i in 20:expect(g.act("."),"guard lock")
    expect(g.mode=="lost" and g.life==0 and g.steps==20,"loss after 20 guards")
    invalid(g,"E")
    print("MODEL ",checks," checks, ",failures," failed")
    quit(1 if failures else 0)
