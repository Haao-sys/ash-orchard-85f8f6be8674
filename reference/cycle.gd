extends RefCounted
## Action -> collectibles -> escape -> vent pulse -> monster intents -> retreat or next round.
const Map=preload("res://helix.gd")
const NAMES:=["Flint","Canteen","Beetle shell","Cold ash","Hemlock","Silk cord","Hearth seed","Bellflower"]
const LABELS:=["+1 to contact damage","+2 maximum sap, refill","Guard prevents 2 damage","Ignore the vent pulse","Bolt gains +1 damage","Blink costs 1 less sap","Gain 4 life and +4 max life","Recover 2 life after each kill"]
const HEALTH:={"Husk":4,"Thorn":3,"Teller":3,"Crown":14}
const ATTACK:={"Husk":2,"Thorn":2,"Teller":3,"Crown":4}
const BOSS:="Crown"
const SCALES:=[1,2,3,5,8]
var run_id:=Map.DEFAULT
var depth:=0
var field:Dictionary
var buds:Array=[]
var hostiles:Array=[]
var actor:=Map.HOME
var steps:=0
var turns:=0
var life:=17
var max_life:=17
var sap:=4
var max_sap:=5
var flasks:=1
var mode:="play"
var score:=0
var earned:=[]
var options:=[]
var history:=[]
var events:=[]
var rejected:=""
var logs:=[]
var stats:={}
var cause:=""
func _init(n:int=Map.DEFAULT)->void:reset(n)
func reset(n:int)->void:
    run_id=clampi(n,0,999999);depth=0;steps=0;turns=0;life=17;max_life=17;sap=4;max_sap=5;flasks=1
    mode="play";score=0;earned=[];history=[];events=[];rejected="";cause=""
    stats={"picks":0,"kills":0,"bonks":0,"fires":0,"blinks":0,"guard":0,"doses":0,"pushes":0,"cancels":0,"burns":0,"spoils":0,"damage":0}
    logs=[]
    enter(0)
func enter(i:int)->void:
    depth=i
    field=Map.build(run_id,depth)
    buds=field.buds
    actor=Map.HOME;turns=0
    hostiles=[];options=[];mode="play"
    for a in field.spawns:
        hostiles.append(spawn(a[0],a[1],hostiles.size()))
    for t in field.draft:
        if not t in earned:options.append(t)
        if options.size()>=3:break
    log_line("Entered "+Map.EPITHETS[depth]+".")
func spawn(kind:String,p:Vector2i,id:int)->Dictionary:
    return {"kind":kind,"p":p,"life":HEALTH[kind],"id":id,"danger":[],"rest":0,"times":0,"stun":false}
func log_line(s:String)->void:
    logs.push_front(s)
    if logs.size()>4:logs.resize(4)
func fx(name:String,p:Vector2i,to:Vector2i=Map.NONE,n:=0)->void:
    events.append([name,p,to,n])
func reject(s:String)->bool:rejected=s;return false
func open_gate()->bool:
    if not buds.is_empty():return false
    for e in hostiles:
        if e.kind==BOSS:return false
    return true
func enemy(p:Vector2i)->Dictionary:
    for e in hostiles:
        if e.p==p:return e
    return {}
func walk(p:Vector2i)->bool:return Map.walkable(field.blocks,p)
func hot(p:Vector2i,step:int)->bool:
    return field.vents.has(p) and (step+field.vents[p])%4==0
func hurt(raw:int,reason:String,shield:=0)->int:
    var lost:=mini(life,maxi(0,raw-shield))
    life-=lost;stats.damage+=lost
    if lost>0:fx("damage",actor,Map.NONE,-lost);log_line(reason+"  -"+str(lost)+" life")
    if life<=0:mode="lost";cause=reason;log_line("The run ends here.")
    return lost
func heal(bonus:int)->int:
    var more:=mini(max_life-life,bonus)
    life+=more
    if more>0:fx("heal",actor,Map.NONE,more)
    return more
func strike(e:Dictionary,loss:int,source:String)->void:
    var p:Vector2i=e.p
    e.life-=loss
    fx("hit",p,Map.NONE,-loss)
    if e.life<=0:
        hostiles.erase(e);stats.kills+=1
        var reward:=100 if e.kind==BOSS else 20
        score+=reward
        if source=="vent":stats.spoils+=1
        if 7 in earned:heal(2)
        log_line("%s felled   +%d"%[e.kind,reward])
        fx("kill",p)
func next_in_ray(p:Vector2i,d:Vector2i,n:int)->Dictionary:
    for i in range(1,n+1):
        var q:=p+i*d
        if not walk(q):break
        var e:=enemy(q)
        if not e.is_empty():return e
    return {}
func fire(direction:int)->bool:
    if sap<2:return reject("Need two sap. Guard to refill.")
    var d:Vector2i=Map.DIR[direction]
    var e:=next_in_ray(actor,d,4)
    if e.is_empty():return reject("No clear target within four hexes.")
    var p:Vector2i=e.p;var dest:=p+d
    sap-=2;stats.fires+=1
    fx("bolt",actor,p)
    if not e.danger.is_empty():stats.cancels+=1
    e.danger=[];e.stun=true
    var hit:=3+int(4 in earned)
    if e.kind!=BOSS:
        if not walk(dest) or not enemy(dest).is_empty():
            hit+=2;fx("crush",p)
        else:
            e.p=dest;stats.pushes+=1
            fx("push",p,dest)
    strike(e,hit,"bolt")
    return true
func collect()->void:
    if actor in buds:
        buds.erase(actor);score+=40;stats.picks+=1
        sap=mini(max_sap,sap+1);fx("bud",actor);log_line("Saved a seed   +40")
        if open_gate():log_line("Stair unlocked.")
    if field.items.has(actor):
        var item:String=field.items[actor]
        if item=="flask" and flasks>=3:return
        if item=="dew" and life>=max_life:return
        if item=="sun" and sap>=max_sap:return
        field.items.erase(actor)
        if item=="flask":flasks+=1
        if item=="dew":heal(3)
        if item=="sun":sap=mini(max_sap,sap+3)
        fx(item,actor);log_line("Picked up "+item+".")
func attack_cells(e:Dictionary)->Array:
    var p:Vector2i=e.p
    var n:=Map.dist(actor,p)
    var points:=[]
    if e.kind=="Husk":
        if n==1:points.append(actor)
    elif e.kind=="Thorn":
        for step in Map.DIR:
            var line:=[]
            for i in range(1,5):
                var q:Vector2i=p+i*step
                if not walk(q):break
                line.append(q)
            if actor in line:return line
    elif e.kind=="Teller":
        if n<=3:
            points=[actor]
            var d:int=(turns+e.id)%6
            for k in [d,(d+3)%6]:
                var q:Vector2i=actor+Map.DIR[k]
                if walk(q):points.append(q)
    elif e.kind==BOSS:
        if n<=3:
            if e.times%2==0:
                for q in Map.tiles():
                    if walk(q) and Map.dist(p,q)==n:points.append(q)
            else:
                for q in Map.tiles():
                    if walk(q) and q!=p and Map.dist(q,actor)<=1:points.append(q)
    return points
func advance(e:Dictionary)->void:
    var walls:={}
    for other in hostiles:
        if other.id!=e.id:walls[other.p]=true
    var dist:=Map.reach(field.blocks,actor,walls)
    var best:int=dist.get(e.p,2000)
    var moved:Vector2i=e.p
    for k in 6:
        var i:int=(k+e.id+turns)%6
        var q:Vector2i=e.p+Map.DIR[i]
        if q!=actor and dist.get(q,2001)<best:
            moved=q;best=dist[q]
    if moved!=e.p:
        fx("march",e.p,moved,e.id)
        e.p=moved
func monsters(guard:int)->void:
    for e in hostiles:
        if e.stun:e.stun=false;continue
        if not e.danger.is_empty():
            if actor in e.danger:hurt(ATTACK[e.kind],e.kind,guard)
            fx("swing",e.p,actor)
            e.danger=[];e.rest=1 if e.kind!=BOSS else 0;e.times+=1
            if life<=0:return
        elif e.rest>0:e.rest-=1
        else:
            var planned:=attack_cells(e)
            if planned.is_empty():advance(e)
            else:e.danger=planned;fx("warn",e.p)
func blink_cost()->int:return 2-int(5 in earned)
func choose(i:int)->bool:
    if mode!="draft" or i<0 or i>=options.size():return reject("Pick a listed graft.")
    var k:int=options[i]
    if k in earned:return reject("Graft already active.")
    earned.append(k)
    if k==1:max_sap+=2
    if k==6:max_life+=4;life+=4
    life=mini(max_life,life+3)
    sap=max_sap
    log_line("Graft: "+NAMES[k])
    history.append(str(i+1))
    enter(depth+1)
    return true
func act(code:String)->bool:
    events=[];rejected=""
    if mode=="draft" and code in ["1","2","3"]:return choose(int(code)-1)
    if mode!="play":return reject("Run is locked.")
    var shield:=0
    if code==".":
        shield=2 if 2 in earned else 1
        stats.guard+=1
        sap=mini(max_sap,sap+2);fx("guard",actor)
    elif code=="V":
        if flasks==0:return reject("No flask.")
        if life==max_life:return reject("Already at full life.")
        stats.doses+=1;flasks-=1;heal(6)
    else:
        if code.length() not in [1,2]:return reject("Unknown action.")
        var idx:=Map.KEYS.find(code.right(1))
        if idx<0:return reject("Choose a direction.")
        var d:Vector2i=Map.DIR[idx]
        if code.length()==1:
            var p:=actor+d
            if not walk(p):return reject("Solid wall or chasm.")
            var e:=enemy(p)
            if e.is_empty():
                fx("step",actor,p);actor=p
            else:
                stats.bonks+=1;strike(e,2+int(0 in earned),"melee")
                sap=mini(max_sap,sap+1)
        elif code.begins_with("F"):
            if not fire(idx):return false
        elif code.begins_with("C"):
            if sap<blink_cost():return reject("Need sap for a blink.")
            var to:=actor+2*d
            if not walk(to) or not enemy(to).is_empty():return reject("Blink needs a free landing.")
            sap-=blink_cost();stats.blinks+=1
            fx("blink",actor,to);actor=to
        else:return reject("Unknown mode.")
    history.append(code)
    turns+=1;steps+=1
    collect()
    if actor==Map.EXIT and open_gate():
        score+=60;log_line("Stair reached   +60")
        if depth==4:
            mode="won";score+=life*2
            fx("win",actor)
        else:mode="draft";fx("gate",actor)
        return true
    if hot(actor,turns) and not 3 in earned:
        stats.burns+=1;hurt(2,"Cinders",shield)
        if life<=0:return true
    for e in hostiles.duplicate():
        if hot(e.p,turns):strike(e,2,"vent")
    monsters(shield)
    return true
func digest()->String:
    return str([run_id,depth,field,hostiles,actor,steps,turns,life,max_life,sap,max_sap,flasks,mode,score,earned,options,history,logs,stats,cause])
func predict(code:String)->Dictionary:
    # Sandbox forward model. Preserve the field/buds alias only inside the clone.
    var next=get_script().new(run_id)
    for key in ["depth","actor","steps","turns","life","max_life","sap","max_sap","flasks","mode","score","cause"]:
        next.set(key,get(key))
    for key in ["field","hostiles","earned","options","history","logs","stats"]:
        next.set(key,get(key).duplicate(true))
    next.buds=next.field.buds
    if not next.act(code):return {"ok":false,"warning":next.rejected}
    return {"ok":true,"life":next.life,"sap":next.sap,"mode":next.mode,
        "delta":next.score-score,"kills":next.stats.kills-stats.kills,"actor":next.actor,
        "danger":next.stats.damage-stats.damage,"digest":next.digest()}
