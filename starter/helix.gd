extends RefCounted
## Layout library for an axial hexagonal grid. All games and tests use a stable iteration order.
const DIR:=[Vector2i(0,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,1),Vector2i(-1,0)]
const KEYS:="QWEDSA"
const NONE:=Vector2i(32,32)
const RADIUS:=4
const HOME:=Vector2i(-3,2)
const EXIT:=Vector2i(3,-2)
const STAR:=Vector2i(1,0)
const DEFAULT:=7029
const EPITHETS:=["The Root Cellar","Cinder Pools","Orchid Gate","Violet Furnace","The Orchard Heart"]
const COLOURS:=["46574a","524541","414b56","51415a","59433d"]
const THREATS:=[
    ["Husk","Husk","Thorn"],
    ["Husk","Thorn","Teller","Husk"],
    ["Husk","Husk","Thorn","Thorn","Teller"],
    ["Husk","Thorn","Teller","Husk","Thorn","Teller"],
    ["Crown","Thorn","Teller","Husk","Husk","Thorn"]
]
static func dist(x:Vector2i,y:Vector2i=Vector2i.ZERO)->int:
    var d:=x-y
    return maxi(maxi(absi(d.x),absi(d.y)),absi(d.x+d.y))
static func tiles()->Array[Vector2i]:
    var cells:Array[Vector2i]=[]
    for r in range(-RADIUS,RADIUS+1):
        for q in range(-RADIUS,RADIUS+1):
            var p:=Vector2i(q,r)
            if dist(p)<=RADIUS:cells.append(p)
    return cells
static func walkable(blocks:Dictionary,p:Vector2i)->bool:
    return dist(p)<=RADIUS and not blocks.has(p)
static func reach(blocks:Dictionary,start:Vector2i,other:Dictionary={})->Dictionary:
    if not walkable(blocks,start):return {}
    var d:={start:0}
    var frontier:Array[Vector2i]=[start]
    var i:=0
    while i<frontier.size():
        var p:=frontier[i]
        i+=1
        for step in DIR:
            var q:Vector2i=p+step
            if walkable(blocks,q) and not d.has(q) and not other.has(q):
                frontier.append(q);d[q]=d[p]+1
    return d
static func permute(a:Array,r:RandomNumberGenerator)->void:
    for i in range(a.size()-1,0,-1):
        var j:=r.randi_range(0,i)
        var p=a[i];a[i]=a[j];a[j]=p
static func build(run_id:int,floor_id:int)->Dictionary:
    var depth:=clampi(floor_id,0,4)
    var rng:=RandomNumberGenerator.new()
    rng.seed=110179+posmod(run_id,1000000)*10007+depth*12289
    var cells:=tiles()
    var candidates:=cells.duplicate()
    permute(candidates,rng)
    var blocks:={}
    for p in candidates:
        if p in [HOME,EXIT,STAR] or dist(p,HOME)<=1 or dist(p,EXIT)<=1:continue
        if blocks.size()==8+depth:break
        blocks[p]="void" if blocks.size()%3==0 else "basalt"
        if reach(blocks,HOME).size()+blocks.size()!=cells.size():blocks.erase(p)
    var used:={HOME:true,EXIT:true,STAR:true}
    var buds:Array[Vector2i]=[]
    for i in (3 if depth==3 else 2):
        var best:=NONE
        var merit:=-1
        for p in candidates:
            if blocks.has(p) or used.has(p):continue
            var score:=mini(dist(p,HOME),dist(p,EXIT))
            for b in buds:score=mini(score,dist(p,b))
            var appeal:=mini(4,score)*5+rng.randi_range(0,7)
            if appeal>merit:merit=appeal;best=p
        used[best]=true;buds.append(best)
    var items:={}
    permute(candidates,rng)
    for item in ["dew","sun","sun","flask","dew"]:
        for p in candidates:
            if blocks.has(p) or used.has(p):continue
            used[p]=true;items[p]=item;break
    var spawns:=[]
    for kind in THREATS[depth]:
        var where:=STAR
        if kind!="Crown":
            where=NONE
            for p in candidates:
                if blocks.has(p) or used.has(p) or dist(p,HOME)<3:continue
                where=p;break
        used[where]=true;spawns.append([kind,where])
    var vents:={}
    for p in candidates:
        if blocks.has(p) or used.has(p) or dist(p,HOME)<=1:continue
        vents[p]=rng.randi_range(0,3)
        if vents.size()==3+depth:break
    var relics:=[0,1,2,3,4,5,6,7]
    permute(relics,rng)
    return {"depth":depth,"blocks":blocks,"spawns":spawns,"buds":buds,"items":items,"vents":vents,"draft":relics}
