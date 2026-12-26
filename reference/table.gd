extends "res://atlas.gd"
## Presentation state is deliberately separate from the pure, turn-based model.
const Game=preload("res://cycle.gd")
const AXES:=[KEY_Q,KEY_W,KEY_E,KEY_D,KEY_S,KEY_A]
const TAGS:=["F","C",".","V"]
const COMMANDS:=["Thorn bolt","Blink","Guard","Flask"]
const SPEEDS:=[.72,.34,.125,.046]
var world:=Game.new()
var panel:="field"
var saved_panel:="field"
var aim:=""
var elapsed:=.55
var hint:=""
var lifetime:=0.
var hover:=Map.NONE
var pointer:=Vector2(-1,-1)
var request_seed:=""
var last_code:=""
var motion:=[]
var high:=0
var runs:=0
var replay:=[]
var watch:=false
var hold:=false
var cursor:=0
var pace:=1
var countdown:=0.
var cached:=false
var paints:=[]
var debug_pause:=false
var inspection:=[]
var prediction:={}
func forecast()->Dictionary:
    if watch or panel!="field" or world.mode!="play":return {}
    var op:=""
    if hover!=Map.NONE:
        if hover==world.actor and aim=="":op="."
        elif valid(hover):op=aim+Map.KEYS[aim_dir(hover)]
    elif action_button(2).has_point(pointer):op="."
    elif action_button(3).has_point(pointer):op="V"
    if op=="":return {}
    var key:=[world.run_id,world.history.size(),op]
    if key!=inspection:
        inspection=key
        prediction=world.predict(op)
    return prediction
func _ready()->void:
    prepare_paint()
    queue_redraw()
func prepare_paint()->void:
    paints=[]
    for p in grid:
        var hue:=Color(Map.COLOURS[world.depth])
        var d:=cos(5.21*p.x-3.7*p.y+world.run_id*.1)*.047
        hue=hue.lightened(d) if d>0 else hue.darkened(-d)
        paints.append(hue)
func _process(delta:float)->void:
    if debug_pause:return
    advance_clock(minf(.09,delta))
    queue_redraw()
func advance_clock(dt:float)->void:
    age+=dt
    if panel!="field":return
    elapsed+=dt;lifetime-=dt
    if watch and not hold:
        countdown-=dt
        if countdown<=0:
            if cursor<replay.size():
                var code:String=replay[cursor]
                if not issue(code,true):
                    stop_replay();notify("Replay diverged. Retry the seed.");return
                cursor+=1
                countdown=SPEEDS[pace]
                if world.mode=="draft":countdown=maxf(.68,2*countdown)
            if cursor>=replay.size():stop_replay()
func start_run(n:int)->void:
    inspection=[];prediction={}
    world.reset(n);motion=[];aim="";elapsed=.6
    panel="field";hover=Map.NONE;last_code=""
    lifetime=0.;hint="";request_seed=""
    cached=false
    if not watch:runs+=1
    prepare_paint()
func begin_replay()->void:
    if not world.mode in ["won","lost"]:return
    replay=world.history.duplicate()
    cursor=0;watch=true;hold=false;countdown=.48
    start_run(world.run_id)
func stop_replay()->void:
    watch=false;hold=false;cursor=0;replay=[]
func notify(s:String)->void:
    hint=s;lifetime=2.4
func issue(code:String,from_tape:=false)->bool:
    if panel!="field" or (watch and not from_tape):return false
    var depth:int=world.depth
    if not world.act(code):
        notify(world.rejected)
        return false
    inspection=[]
    motion=world.events.duplicate(true);last_code=code;aim=""
    if depth!=world.depth:
        prepare_paint();notify("Grafted "+Game.NAMES[world.earned.back()]+".")
    else:lifetime=0.
    elapsed=0.
    high=maxi(high,world.score)
    return true
func mode_key(key:String)->void:
    if key in ["F","C"]:
        aim="" if aim==key else key
        lifetime=0.
    elif key in [".","V"]:issue(key)
    else:issue(aim+key)
func action_button(i:int)->Rect2:
    return Rect2(1097+(i%2)*199,441+floori(i/2.)*71,190,61)
func nav_box(i:int)->Rect2:return Rect2(1097+i*133,875,125,53)
func card(i:int)->Rect2:return Rect2(183+397*i,330,377,309)
func end_box(i:int)->Rect2:return Rect2(319+305*i,654,283,71)
func keycap(i:int)->Vector2:
    return Vector2(902,802)+Vector2((Map.DIR[i].x+Map.DIR[i].y*.5)*65,Map.DIR[i].y*53)
func hit_tile(p:Vector2)->Vector2i:
    var best:=Map.NONE
    var d:=9999.
    for q in grid:
        var v:=(p-pt(q)).abs()
        if v.x<=53.8 and v.y<=53.-v.x*.49 and v.length()<d:
            d=v.length();best=q
    return best
func aim_dir(q:Vector2i)->int:
    for i in 6:
        var d:Vector2i=Map.DIR[i]
        var here:=world.actor+d
        if aim=="" and here==q:return i
        if aim=="C" and here+d==q:return i
        if aim=="F":
            for j in range(1,5):
                var p:=world.actor+j*d
                if not world.walk(p):break
                if p==q:return i
                if not world.enemy(p).is_empty():break
    return -1
func back()->void:
    if panel=="guide":panel=saved_panel
    elif panel!="field":panel="field";request_seed=""
    elif watch:hold=not hold
    elif aim!="":aim="";lifetime=0
    elif world.mode=="play":panel="pause"
func manual()->void:
    if panel=="guide":back()
    else:saved_panel=panel;panel="guide"
func new_prompt()->void:
    request_seed=str((world.run_id+7919)%1000000)
    cached=true;panel="seed"
func next_seed()->void:
    var n:=(world.run_id+7919)%1000000
    stop_replay();start_run(n)
func terminal(i:int)->void:
    if i==2:begin_replay()
    else:
        stop_replay()
        if i==0:start_run(world.run_id)
        else:next_seed()
func nav(i:int)->void:
    if i==0:manual()
    elif i==1:
        if watch or world.steps>0:panel="confirm"
        else:start_run(world.run_id)
    else:new_prompt()
func seed_digit(d:int)->void:
    if cached:request_seed="";cached=false
    if request_seed.length()<6:request_seed+=str(d)
func apply_seed()->void:
    if request_seed!="":
        stop_replay();start_run(int(request_seed))
func keyboard(k:int)->void:
    if k in [KEY_H,KEY_F1,KEY_TAB]:
        manual();return
    if k==KEY_ESCAPE:back();return
    if panel=="guide":
        if k in [KEY_SPACE,KEY_ENTER]:back()
        return
    if panel=="seed":
        if k>=KEY_0 and k<=KEY_9:seed_digit(k-KEY_0)
        elif k>=KEY_KP_0 and k<=KEY_KP_9:seed_digit(k-KEY_KP_0)
        elif k==KEY_BACKSPACE:request_seed=request_seed.left(-1);cached=false
        elif k in [KEY_ENTER,KEY_KP_ENTER]:apply_seed()
        return
    if panel=="confirm":
        if k in [KEY_R,KEY_ENTER,KEY_Y]:
            stop_replay();start_run(world.run_id)
        elif k==KEY_N:back()
        return
    if k==KEY_R:
        nav(1);return
    if k==KEY_N:
        new_prompt();return
    if panel=="pause":
        if k in [KEY_P,KEY_ENTER,KEY_SPACE]:panel="field"
        return
    if watch:
        if k in [KEY_P,KEY_SPACE]:hold=not hold
        if k in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_RIGHT]:pace=mini(pace+1,3)
        if k in [KEY_MINUS,KEY_KP_SUBTRACT,KEY_LEFT]:pace=maxi(pace-1,0)
        if k==KEY_X:terminal(0)
        return
    if world.mode in ["won","lost"]:
        if k in [KEY_ENTER,KEY_1]:terminal(0)
        elif k==KEY_2:terminal(1)
        elif k in [KEY_3,KEY_T]:terminal(2)
        return
    if world.mode=="draft":
        if k in [KEY_1,KEY_2,KEY_3]:issue(str(k-KEY_1+1))
        return
    if k==KEY_P:panel="pause";return
    if AXES.has(k):mode_key(Map.KEYS[AXES.find(k)])
    elif k==KEY_F:mode_key("F")
    elif k==KEY_C:mode_key("C")
    elif k==KEY_V:mode_key("V")
    elif k==KEY_SPACE:mode_key(".")
    elif k==KEY_LEFT:mode_key("A")
    elif k==KEY_RIGHT:mode_key("E")
func click(p:Vector2)->void:
    if panel=="guide":back();return
    if panel=="confirm":
        if Rect2(481,535,267,59).has_point(p):terminal(0)
        elif Rect2(786,535,267,59).has_point(p):back()
        return
    if panel=="pause":
        if Rect2(610,511,316,62).has_point(p):back()
        elif Rect2(610,586,316,52).has_point(p):manual()
        return
    if panel=="seed":
        for i in 10:
            if Rect2(418+70*i,473,61,56).has_point(p):seed_digit(i);return
        if Rect2(448,567,196,56).has_point(p):request_seed="";cached=false
        elif Rect2(669,567,196,56).has_point(p):apply_seed()
        elif Rect2(890,567,196,56).has_point(p):back()
        return
    if watch:
        if p.y>878 and p.x<1050:
            if p.x<267:hold=not hold
            elif p.x<549:pace=(pace+1)%4
            elif p.x>770:terminal(0)
        return
    if world.mode=="draft":
        for i in 3:
            if card(i).has_point(p):issue(str(i+1));return
        return
    if world.mode in ["won","lost"]:
        for i in 3:
            if end_box(i).has_point(p):terminal(i);return
        return
    for i in 3:
        if nav_box(i).has_point(p):nav(i);return
    for i in 4:
        if action_button(i).has_point(p):mode_key(TAGS[i]);return
    for i in 6:
        if p.distance_to(keycap(i))<26.:mode_key(Map.KEYS[i]);return
    if p.distance_to(Vector2(902,802))<23.:mode_key(".");return
    var q:=hit_tile(p)
    if q==Map.NONE:return
    if q==world.actor:
        if aim=="":issue(".")
        else:aim=""
        return
    var i:=aim_dir(q)
    if i>=0:mode_key(Map.KEYS[i])
    else:notify("Click a lit hex or choose a direction.")
func _unhandled_input(e:InputEvent)->void:
    if e is InputEventMouseMotion:
        pointer=e.position;hover=hit_tile(pointer)
    if e is InputEventMouseButton and e.pressed:
        pointer=e.position;hover=hit_tile(pointer)
        if e.button_index==MOUSE_BUTTON_LEFT:click(e.position)
        elif e.button_index==MOUSE_BUTTON_RIGHT:back()
    if e is InputEventKey and e.pressed and not e.echo and not e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
        keyboard(e.keycode if e.keycode!=KEY_NONE else e.physical_keycode)
    queue_redraw()
func bounds(p:Vector2i)->String:
    return "%+d  %+d"%[p.x,p.y]
func risk(p:Vector2i)->int:
    var total:=0
    if world.hot(p,world.turns+1) and not 3 in world.earned:total+=2
    for e in world.hostiles:
        if p in e.danger:total+=Game.ATTACK[e.kind]
    return total
func valid(p:Vector2i)->bool:
    if not world.walk(p) or watch:return false
    var j:=aim_dir(p)
    if j<0:return false
    if aim=="C":return world.sap>=world.blink_cost() and world.enemy(p).is_empty()
    if aim=="F":return world.sap>=2 and not world.next_in_ray(world.actor,Map.DIR[j],4).is_empty()
    return true
func sources(p:Vector2i)->String:
    var all:=PackedStringArray()
    if world.hot(p,world.turns+1) and not 3 in world.earned:all.append("Vent")
    for e in world.hostiles:
        if p in e.danger and not e.kind in all:all.append(e.kind)
    return " + ".join(all)
func grounds()->void:
    var dusk:Color=Color(Map.COLOURS[world.depth]).darkened(.535)
    blend4(Vector2(0,0),Vector2(1057,0),Vector2(1057,960),Vector2(0,960),dusk,Color("100f19"))
    for i in range(13):
        var px:=i*89+sin(i*3.)*27
        var bark:=dusk.darkened(.22+absf(cos(i*2))*.23)
        outline(Vector2(px,0),[-27,0,17,0,19,190,8,470,31,959,-44,959,-10,500,-3,205],bark)
        for j in range(3):
            twig(Vector2(px,299+254*j),7,20+i%3,(-1 if (i+j)%2==0 else 1)*.76,bark,float(i*j))
    for s in [-1,1]:
        for i in 6:
            var root:=Vector2(529+(514-i*36)*s,914-i*11)
            twig(root,8+i%4,23.,s*.38,Color("121721"),i)
            twig(root,6,18.,-s*.47,Color("142322"),i*1.41)
    for i in 88:
        var t:=12.65*i
        var glint:=Vector2(20+posmod(i*431,1011)+sin(age*.29+t)*7,103+fposmod(i*167.+age*(-5.-i%15),774.))
        var lum:=.47+.38*sin(t+age*1.84)
        dot(glint,1.6+cos(t),Color(HONEY,lum))
        if i%7==0:halo(glint,11,SUN,lum*.17)
    for i in 5:
        oval(CENTER+Vector2(0,52+i*9),Vector2(467-i*3,369-i*1.7),Color(INK,.15),0,48)
func deck()->void:
    for layer in 2:
        for j in grid.size():
            var cell:=grid[j]
            var p:=pt(cell)
            var buried:bool=world.field.blocks.get(cell,"")=="void"
            var shade:Color=paints[j]
            if layer==0:
                if not buried:
                    hextile(p+Vector2(0,20),54.,shade.darkened(.6),INK,2.)
                    outline(p,[-51,24,0,49,0,71,-51,45],shade.darkened(.43))
                    if Map.dist(cell)==4 and cell.y>=0 and j%3==1:
                        points(p,[-19,43,-15,81,-4,91,4,119],OLIVE,2.)
                        leaf(p+Vector2(-14,78),17,-2.6,OLIVE,FIR)
                        leaf(p+Vector2(-6,93),13,2.31,OLIVE,FIR)
                continue
            if buried:
                hextile(p,52.,Color("111420"),Color("4f5356"),2)
                for i in 2:
                    points(p+Vector2(i*16-8,-2+i*6),[-9,-9,0,0,9,-9],Color("34303a"),2)
                continue
            var glow:=valid(cell)
            if glow:shade=shade.lerp(Color("889e89") if aim=="" else Color("458f91"),.21)
            var hue:=BLUE if aim!="" else Color("95c6aa")
            var rim:=shade.lightened(.146)
            if Map.dist(cell)==4:rim=Color("8a8464")
            var danger:=risk(cell)
            var rail:=hue if glow else rim
            if danger:rail=CORAL;shade=shade.lerp(Color("ab383e"),.375+.041*cos(age*5.))
            if cell==world.actor and not danger:rail=SUN;shade=shade.lerp(OLIVE,.34)
            if cell in world.buds:rail=HONEY
            if cell==Map.EXIT and world.open_gate():rail=HONEY
            hextile(p,52.,shade,rail,(2.87 if (danger or cell==world.actor) else 1.63))
            hextile(p,47.7,Color.TRANSPARENT,Color(rail,.19),1.)
            for t in 5:
                var offset:=Vector2(-34+posmod(17*t+7*j,64),-26+posmod(27*t+3*j,49))
                var a:=p+offset
                ln(a,a+Vector2(2.+posmod(j+t,5),-1),Color(rail,.22),1.9)
            if (j+2)%4==0:
                points(p,[-40,-6,-25,-12,-21,-20,-9,-31],Color(INK,.23),2)
            if j%3==1:cluster(p+Vector2(28,13),j,Color(OLIVE,.84))
            if j%5==3:cluster(p+Vector2(-29,-7),j,FIR.lightened(.10))
            if j%4==3:oval(p+Vector2(-21,18),Vector2(7,4),shade.darkened(.21))
            if danger:
                hextile(p,46.,Color.TRANSPARENT,Color(CORAL,.71),1.81)
                var warn:=p+Vector2(33,-18)
                jewel(warn,13,ROSE)
                mid(warn+Vector2(0,5),str(danger),14,CHALK,28.)
            if glow and not danger:
                var dx:=aim_dir(cell)
                if aim!="F" or Map.dist(cell,world.actor)==1:
                    var spot:=p+Vector2(-31,18)
                    dot(spot,11,Color(INK,.82))
                    mid(spot+Vector2(0,5),Map.KEYS[dx],14,hue,25.)
            if cell==hover:hextile(p,49.3,Color(CHALK,.06),CHALK,2.45)
    if hover!=Map.NONE and aim=="F" and aim_dir(hover)>=0:
        var e:=world.next_in_ray(world.actor,Map.DIR[aim_dir(hover)],4)
        if not e.is_empty():draw_dashed_line(pt(world.actor),pt(e.p),BLUE,3,10.)
func follower(p:Vector2i,key:String,fallback:Vector2,id:=-1)->Vector2:
    if elapsed>=SPEED:return fallback
    for a in motion:
        if a[0]==key and a[2]==p and (id<0 or id==a[3]):
            var k:=elapsed/SPEED
            return pt(a[1]).lerp(fallback,smoothstep(0.,1.,k))+Vector2(0,-sin(k*PI)*10)
    return fallback
func paint_actors()->void:
    for j in grid.size():
        var cell:=grid[j]
        var p:=pt(cell)
        if cell in world.field.blocks:
            if world.field.blocks[cell]=="basalt":stone(p,j)
            continue
        if cell in world.field.vents:
            var remains:=4-posmod(world.turns+world.field.vents[cell],4)
            vent(p,remains)
        if cell==Map.EXIT:stair(p,world.open_gate())
        var e:=world.enemy(cell)
        var shift:=Vector2(33,-6) if (not e.is_empty() or cell==world.actor) else Vector2(0,-3)
        var scale_item:=.67 if shift.x>0 else 1.03
        if cell in world.buds or cell in world.field.items:
            var kind:String="bud" if cell in world.buds else world.field.items[cell]
            oval(p+shift+Vector2(0,20),Vector2(16,6),Color(INK,.31))
            small_pick(p+shift+Vector2(0,2.7*sin(age*2.8+j)),kind,scale_item*(1.32 if kind=="bud" else 1.))
        if not e.is_empty():
            var q:=follower(cell,"march",p,e.id)
            q=follower(cell,"push",q)
            var warning:bool=not e.danger.is_empty()
            var resting:bool=e.rest>0
            foe(q,e.kind,warning,resting)
            var bar:=q+Vector2(-22,22)
            var head:=22. if e.kind!="Crown" else 30.
            bar.x=q.x-head
            vbox(bar-Vector2(2,2),head*2+4,9,INK)
            vbox(bar,head*2*e.life/Game.HEALTH[e.kind],5,HONEY if e.kind=="Crown" else CORAL)
            for i in range(1,Game.HEALTH[e.kind]):
                var from:=bar+Vector2(i*head*2/Game.HEALTH[e.kind],0)
                ln(from,from+Vector2(0,5),INK,1.)
            if warning or resting:
                var badge:=q+Vector2(-26,-26)
                dot(badge,10,ROSE if warning else DARK)
                mid(badge+Vector2(0,6),"!" if warning else "z",17,CHALK,22)
        if cell==world.actor:
            var q:=follower(cell,"step",p)
            q=follower(cell,"blink",q)
            var offset:=0.
            if elapsed<SPEED:offset=sin(elapsed/SPEED*PI)
            oval(q+Vector2(0,16),Vector2(32,14),Color(HONEY,.4))
            pilgrim(q,1.10,offset)
            if aim!="":chip(q+Vector2(-31,-35),aim,BLUE,15.)
    if elapsed<.6:
        for fx in motion:flash(fx)
func flash(a:Array)->void:
    var kind:String=a[0]
    var p:=pt(a[1])
    var u:=elapsed/.60
    var clr:=Color(BLUE,1.-u)
    if kind in ["blink","bolt","push"] and u<.6:
        var dest:=pt(a[2])
        var w:=.6-u
        ln(p,dest,Color(BLUE,w*.49),w*19.)
        ln(p,dest,Color(CHALK,w),w*6.)
        crosslight(p.lerp(dest,minf(u*2.8,1)),w*32,clr)
    if kind in ["bud","guard","warn","kill","crush","swing"]:
        var tone:=CORAL if kind in ["warn","kill","swing","crush"] else HONEY
        hextile(p,20+u*35,Color.TRANSPARENT,Color(tone,1.-u),3*(1.-u))
        for i in 8:
            var offset:=Vector2.from_angle(TAU*i/8+.14)*(20+u*41.)
            crosslight(p+offset,(1.-u)*6,Color(tone,.9-u*.9))
    if kind in ["damage","heal","hit"]:
        var gain:=kind=="heal"
        var q:=p+Vector2(11 if gain else -11,-27-52*u)
        mid(q+Vector2(1,2),"%+d"%a[3],26,Color(INK,1.-u),78)
        mid(q,"%+d"%a[3],26,Color(JADE if gain else CORAL,1.-u),78)
func top()->void:
    blend4(Vector2(0,0),Vector2(1056,0),Vector2(1056,135),Vector2(0,135),Color(INK,.94),Color(INK,0.))
    seedling(Vector2(62,51),1.58)
    ink(Vector2(106,54),"Ash Orchard",38,CHALK)
    ink(Vector2(108,79),"T H E    S E E D    K E E P E R",13,HONEY)
    for i in 5:
        var u:=Vector2(628+58*i,51)
        var lit:=i<=world.depth
        if i<4:ln(u,u+Vector2(58,0),COPPER if lit else EDGE,2.2)
        hextile(u,19.,HONEY if i==world.depth else DARK,HONEY if lit else EDGE,1.9)
        mid(u+Vector2(0,6),str(i+1),18,INK if i==world.depth else CHALK if lit else MUTE,38)
    ink(Vector2(912,41),"TURN",15,MUTE)
    ink(Vector2(906,75),"%03d"%world.steps,31,CHALK)
    vbox(Vector2(0,886),1055,74,Color(INK,.94))
    ln(Vector2(0,886),Vector2(1055,886),Color(EDGE,.8),1.5)
    if not watch:
        var titles:=["Move or hit","Fire in a line","Leap two tiles"]
        var num:=0 if aim=="" else 1 if aim=="F" else 2
        var q:=world.actor if hover==Map.NONE else hover
        var details:=describe(q)
        var future:=forecast()
        if not future.is_empty():
            if future.ok:
                var short:String="Guard" if inspection[-1]=="." else "Drink" if inspection[-1]=="V" else inspection[-1]
                var suffix:="    /    "+str(future.mode).to_upper() if future.mode!="play" else ""
                var report:="%s    →    %d life    ·    %d sap    ·    %+d score    ·    %d defeated%s"%[short,future.life,future.sap,future.delta,future.kills,suffix]
                details=[report,"NEXT TURN    /    "+details[1],CORAL if future.danger>0 else BLUE]
            else:details=[future.warning,"NEXT TURN",CORAL]
        if lifetime>0:details=[hint,"Action log",HONEY]
        ink(Vector2(37,915),titles[num].to_upper(),15,HONEY)
        ink(Vector2(37,941),"Q W E   /   A S D",18,CHALK)
        ln(Vector2(251,903),Vector2(251,944),EDGE,1.5)
        ink(Vector2(278,914),details[1],15,details[2])
        ink(Vector2(278,941),details[0],19,CHALK,747.)
    if not watch:
        for j in 6:
            var p:=keycap(j)
            var v:Vector2i=world.actor+Map.DIR[j]*(2 if aim=="C" else 1)
            var enabled:=valid(v)
            hextile(p,29.,Color("202b2b") if enabled else DARK,HONEY if pointer.distance_to(p)<25 else OLIVE if enabled else EDGE,1.6)
            mid(p+Vector2(0,7),Map.KEYS[j],21,CHALK if enabled else MUTE,44.)
        hextile(Vector2(902,802),26.,DARK,EDGE)
        mid(Vector2(902,808),"hold",14,HONEY,53)
        var title:="Keep moving."
        if world.open_gate():title="Stair unlocked."
        elif world.buds.is_empty():title="Defeat the Crown."
        elif world.steps<=1:title="Save the gold seeds."
        else:title="Find the next seed."
        ink(Vector2(38,783),"T R A I L    N O T E",13,OLIVE.lightened(.39))
        ink(Vector2(38,814),title,20,CHALK,246.)
        ink(Vector2(38,840),"H   Field guide",16,HONEY)
func describe(q:Vector2i)->Array:
    var label:="Moss floor"
    var help:="Move one hex. Standing here costs no life next turn."
    var tint:=MUTE
    if q==world.actor:
        help="Click an adjacent hex to step or attack. Space guards and refills sap."
        label="Keeper"
    if q in world.field.blocks:
        label="Black basalt" if world.field.blocks[q]=="basalt" else "Chasm"
        help="Impassable. Blink across to an empty hex."
    if q in world.field.vents:
        label="Cinder vent";tint=CORAL
        help="Pulse in %d turn(s). Hits the occupant for 2."%(4-posmod(world.turns+world.field.vents[q],4))
    if q in world.buds:label="Orchard seed";tint=HONEY;help="Save this for 40 points and one sap. The stair needs every seed."
    if q in world.field.items:
        var kind:String=world.field.items[q]
        label=kind.capitalize();tint=BLUE
        help={"flask":"Store one more flask. Carry at most three.","sun":"Collect three sap. Unused at full sap.","dew":"Restore three life if wounded."}[kind]
    if q==Map.EXIT:
        label="Sun stair";tint=HONEY
        help="Step here to leave." if world.open_gate() else "Locked. Find every seed and defeat the Crown on the fifth floor."
    var e:=world.enemy(q)
    if not e.is_empty():
        label="%s    %d / %d life    %d damage"%[e.kind,e.life,Game.HEALTH[e.kind],Game.ATTACK[e.kind]]
        tint=CORAL
        help={"Husk":"Adjacent bite.","Thorn":"Strikes four hexes in a straight line.","Teller":"Marks your hex and up to two others.","Crown":"Alternates a ring with a burst. Cannot be pushed."}[e.kind]
        if not e.danger.is_empty():help+="   Strike next turn!"
        elif e.rest>0:help+="   Resting this turn."
    if risk(q)>0:
        help="%d damage marked here by %s. Move or interrupt."%[risk(q),sources(q)]
        tint=CORAL
    if aim!="":
        if aim=="F":help="Choose a clear ray up to four hexes. F again to cancel."
        if aim=="C":help="Choose a free landing two hexes away. C again to cancel."
    return [help,label.to_upper()+"     /     "+bounds(q),tint]
func meter(p:Vector2,name:String,n:int,cap:int,tone:Color)->void:
    if name=="Life":heart(p+Vector2(15,-7),.78,tone)
    else:sunburst(p+Vector2(15,-7),.69,tone)
    ink(p+Vector2(42,0),name,22,PARCH)
    ink(p+Vector2(251,0),"%d  /  %d"%[n,cap],21,tone,133,HORIZONTAL_ALIGNMENT_RIGHT)
    var unit:=387./cap
    for i in cap:
        var point:=p+Vector2(i*unit+2.,16)
        vbox(point,unit-3,11,Color(tone,.18))
        if i<n:
            vbox(point,unit-3,11,tone.darkened(.25))
            vbox(point,unit-3,7,tone)
func button(r:Rect2,label:String,tone:Color=CHALK,lit:=false,sz:=18)->void:
    var hot:=r.has_point(pointer)
    slab(r.position,r.size.x,r.size.y,Color(tone,.24) if hot or lit else DARK,tone if hot or lit else EDGE,8.)
    mid(r.get_center()+Vector2(0,sz*.36),label,sz,tone,r.size.x-5)
func side_panel()->void:
    var base:=1097.
    blend4(Vector2(1056,0),Vector2(1536,0),Vector2(1536,960),Vector2(1056,960),Color("242431"),Color("191923"))
    ln(Vector2(1056,0),Vector2(1056,960),COPPER,2)
    ln(Vector2(1063,0),Vector2(1063,960),Color(COPPER,.36),1)
    var p:=Vector2(base,48)
    ink(p,"FLOOR  %02d  /  05"%(world.depth+1),15,HONEY)
    ink(p+Vector2(166,0),"SEED   %06d"%world.run_id,15,MUTE,220,HORIZONTAL_ALIGNMENT_RIGHT)
    ink(p+Vector2(0,47),Map.EPITHETS[world.depth],33,CHALK,399.)
    ln(Vector2(base,116),Vector2(base+388,116),EDGE)
    meter(Vector2(base,157),"Life",world.life,world.max_life,CORAL)
    meter(Vector2(base,225),"Sap",world.sap,world.max_sap,BLUE)
    slab(Vector2(base,278),387,74,DARK,EDGE)
    seedling(Vector2(base+34,316),.95)
    var max_buds:=3 if world.depth==3 else 2
    ink(Vector2(base+65,309),"SEEDS",14,MUTE)
    ink(Vector2(base+65,335),"%d  /  %d"%[max_buds-world.buds.size(),max_buds],22,HONEY)
    ln(Vector2(base+167,295),Vector2(base+167,336),EDGE)
    ink(Vector2(base+193,309),"SCORE",14,MUTE)
    ink(Vector2(base+193,335),"%04d"%world.score,22,CHALK)
    bottle(Vector2(base+313,316),.82,CORAL)
    ink(Vector2(base+338,326),str(world.flasks),24,CORAL)
    var incoming:=risk(world.actor)
    jewel(Vector2(base+11,384),7.5,CORAL if incoming else JADE)
    ink(Vector2(base+33,391),("Marked here    %d damage"%incoming if incoming else "No strike marked here"),19,CORAL if incoming else JADE)
    ink(Vector2(base,425),"ACTIONS",14,MUTE)
    ink(Vector2(base+130,425),"One action per turn",15,MUTE,258,HORIZONTAL_ALIGNMENT_RIGHT)
    for i in range(4):
        var boxr:=action_button(i)
        var lit:bool=aim==TAGS[i]
        var fee:int=[2,world.blink_cost(),-2,0][i]
        var color:=BLUE if i<2 else HONEY if i==2 else CORAL
        var label:="−%d sap"%fee if i<2 else "+2 sap" if i==2 else "+6 life"
        var enabled:bool=world.sap>=fee if i!=3 else world.flasks>0 and world.life<world.max_life
        var tone:Color=color if enabled else MUTE
        slab(boxr.position,boxr.size.x,boxr.size.y,Color(tone,.14) if lit or boxr.has_point(pointer) else DARK,tone if lit or boxr.has_point(pointer) else EDGE)
        if i==2:chip(boxr.position+Vector2(34,31),"SPC",tone,14.,enabled)
        else:chip(boxr.position+Vector2(34,31),TAGS[i],tone,17.,enabled)
        ink(boxr.position+Vector2(67,26),COMMANDS[i],17,CHALK if enabled else MUTE)
        ink(boxr.position+Vector2(67,46),label,14,tone)
    ink(Vector2(base,607),"GRAFTS",14,MUTE)
    for i in 4:
        var a:=Vector2(base+34+102*i,655)
        if i<world.earned.size():
            relic(a,world.earned[i],.88)
            if pointer.distance_to(a)<35 and panel=="field":
                mid(Vector2(base+189,716),Game.LABELS[world.earned[i]],16,HONEY,387.)
        else:
            hextile(a,30.,Color(INK,.36),EDGE,1.3)
            mid(a+Vector2(0,6),str(i+1),17,EDGE,29)
    ink(Vector2(base,746),"RECENT",14,MUTE)
    for i in world.logs.size():
        ink(Vector2(base,775+i*24),world.logs[i],17,CHALK if i==0 else MUTE,389.)
    if world.steps==0:
        ink(Vector2(base,799),"Find every seed, then take the stair.",17,HONEY,389.)
        ink(Vector2(base,823),"Red hexes are hit next turn.",17,MUTE)
    for i in 3:button(nav_box(i),["H   Help","R   Retry","N   Seed"][i],PARCH,false,16)
func dimmer(w:float,h:float)->void:
    vbox(Vector2.ZERO,1536,960,Color(INK,.81))
    slab(Vector2(768-w/2,480-h/2),w,h,Color("20232a"),COPPER,22)
    slab(Vector2(779-w/2,491-h/2),w-22,h-22,Color.TRANSPARENT,Color(HONEY,.22),16.)
    for i in [-1,1]:jewel(Vector2(768+i*(w/2-11),480),9,COPPER)
func guide()->void:
    dimmer(1328.,826.)
    leaf(Vector2(155,144),33,.28,JADE,FIR)
    ink(Vector2(198,147),"Field guide",39,CHALK)
    ink(Vector2(463,143),"Five floors    /    One life    /    All seeds    /    Break the Crown",20,HONEY)
    ln(Vector2(158,174),Vector2(1375,174),EDGE)
    for j in 4:
        var a:=Vector2(171,236+79*j)
        small_pick(a,["bud","sun","dew","flask"][j],1.04)
        var rows:=[["Gold seed","Take all, then step on the stair. Each gives 40 and 1 sap."],["Sun crystal","Restore up to 3 sap. Leave it at full charge."],["Dew flower","Heals up to 3 now. Stays if already at full life."],["Red flask","Store up to 3. Drink one with V for up to 6 life."]]
        ink(a+Vector2(47,-6),rows[j][0],21,HONEY)
        ink(a+Vector2(47,21),rows[j][1],17,PARCH)
    for j in 4:
        var a:=Vector2(815,234+79*j)
        var kind:String=["Husk","Thorn","Teller","Crown"][j]
        foe(a,kind,false,false,.86)
        var rows:=["Bites an adjacent hex.","Marks a straight line of up to four clear hexes.","Marks your tile and up to two opposite neighbours.","Ring, then burst. Must fall to unlock the last stair."]
        ink(a+Vector2(53,-4),"%s    /    %d life    /    %d hit"%[kind,Game.HEALTH[kind],Game.ATTACK[kind]],20,CORAL)
        ink(a+Vector2(53,22),rows[j],17,PARCH)
    ln(Vector2(153,514),Vector2(1384,514),EDGE)
    var info:=[
        ["Directions","Q W are up-left and up-right. A E move left and right. S D move down-left and down-right. Or click."],
        ["Melee","Bump a neighbour for 2 damage and 1 sap. You stay put. A failed input spends no turn."],
        ["F   +   direction","Pay 2 sap to deal 3, cancel an attack and push one hex. A wall or unit adds 2. Crown resists push."],
        ["C   +   direction","Pay 2 sap to jump two hexes over anything. Land on a free tile. Same skill key cancels aim."],
        ["Space","Guard gains 2 sap and blocks 1 per hit this turn. Red tiles resolve after you act. Dots count down to fire."],
        ["Stair","Choose one of three grafts. Heal 3 and refill sap. Finish with life left. Death resets on retry."],
        ["More","P pauses. R retries. N sets a seed. Replay with T after a run. Hover a legal move to preview it."]]
    for i in info.size():
        var y:=559+i*37
        ink(Vector2(170,y),info[i][0],18,BLUE)
        ink(Vector2(361,y),info[i][1],17,CHALK,1026.)
    mid(Vector2(768,846),"H   /   Esc   /   click anywhere to return",19,HONEY)
func draft()->void:
    dimmer(1288,592)
    mid(Vector2(768,267),"Choose one graft",44,CHALK)
    mid(Vector2(768,302),"The next floor restores 3 life and fills your sap.",20,HONEY,1000)
    for i in 3:
        var rect:=card(i)
        var t:int=world.options[i]
        var over:=rect.has_point(pointer)
        slab(rect.position,rect.size.x,rect.size.y,Color("32333b") if over else DARK,HONEY if over else EDGE,13.)
        var p:=rect.get_center()
        relic(p+Vector2(0,-58),t,1.54)
        mid(p+Vector2(0,39),Game.NAMES[t],29,CHALK,355.)
        mid(p+Vector2(0,78),Game.LABELS[t],19,MUTE,360.)
        chip(p+Vector2(0,121),str(i+1),HONEY,19.)
    mid(Vector2(768,705),"Floor %d cleared      /      %d turns      /      %d points"%[world.depth+1,world.turns,world.score],19,JADE,1000.)
func records()->void:
    dimmer(1076,654)
    var won:=world.mode=="won"
    var tone:=HONEY if won else CORAL
    var g:=world.stats
    if won:seedling(Vector2(768,245),2.07)
    else:foe(Vector2(768,248),"Crown" if world.depth==4 else "Husk",true,false,1.48)
    mid(Vector2(768,345),"The orchard wakes" if won else "A root takes hold",46,CHALK,950.)
    mid(Vector2(768,386),("All eleven seeds are safe." if won else "Felled by "+world.cause+" in "+Map.EPITHETS[world.depth]+".")+"    /    Seed %06d"%world.run_id,20,tone,918.)
    ln(Vector2(324,423),Vector2(1212,423),EDGE)
    for i in 4:
        var a:=Vector2(440+219*i,493)
        mid(a,str([world.score,world.steps,g.picks,g.kills][i]),38,CHALK,220)
        mid(a+Vector2(0,31),["Score","Turns","Seeds","Defeated"][i],16,HONEY,162)
    mid(Vector2(768,577),"%d attacks    /    %d bolts    /    %d interrupts    /    %d jumps    /    %d life lost"%[g.bonks,g.fires,g.cancels,g.blinks,g.damage],18,MUTE,963.)
    mid(Vector2(768,616),"Best score this session     %d"%high,18,JADE,715.)
    for i in 3:button(end_box(i),["1    Retry seed","2    New seed","T    Watch replay"][i],tone,i==0,20)
func overlay()->void:
    if panel=="guide":guide()
    elif panel=="pause":
        dimmer(674,394)
        mid(Vector2(768,394),"Rest at the fire",37,CHALK)
        mid(Vector2(768,446),"Paused   /   Turn %03d"%world.steps,18,HONEY)
        button(Rect2(610,511,316,62),"P    Return",HONEY,true)
        button(Rect2(610,586,316,52),"H    Guide",PARCH)
    elif panel=="confirm":
        dimmer(734,330)
        mid(Vector2(768,424),"Retry seed %06d?"%world.run_id,36,CHALK,653.)
        mid(Vector2(768,474),"This ends the current run and clears all grafts.",18,PARCH,628.)
        button(Rect2(481,535,267,59),"R    Start again",CORAL,true)
        button(Rect2(786,535,267,59),"Esc    Keep playing",PARCH)
    elif panel=="seed":
        dimmer(844,447)
        mid(Vector2(768,345),"Plant a new run",34,CHALK)
        mid(Vector2(768,381),"Enter up to six digits. Starting clears the current run.",19,PARCH,770.)
        mid(Vector2(768,439),"—" if request_seed=="" else request_seed,37,HONEY if not cached else BLUE)
        for i in 10:button(Rect2(418+70*i,473,61,56),str(i),CHALK)
        button(Rect2(448,567,196,56),"Clear",PARCH)
        button(Rect2(669,567,196,56),"Enter    Start",HONEY,true)
        button(Rect2(890,567,196,56),"Esc    Cancel",PARCH)
    elif world.mode=="draft":draft()
    elif world.mode in ["won","lost"]:records()
    if watch and panel=="field":
        vbox(Vector2(0,886),1055,74,INK)
        ink(Vector2(39,930),"SPACE   "+("Resume" if hold else "Pause"),20,HONEY)
        ink(Vector2(286,930),"Speed   "+["0.5x","1x","3x","8x"][pace]+"   +/-",20,BLUE)
        ink(Vector2(564,930),"%03d  /  %03d"%[cursor,replay.size()],20,CHALK)
        ink(Vector2(809,930),"X    End replay",20,CORAL)
func _draw()->void:
    grounds()
    deck()
    paint_actors()
    top()
    side_panel()
    overlay()
